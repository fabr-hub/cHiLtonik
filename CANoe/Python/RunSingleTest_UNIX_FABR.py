#!/home/llocal/bin/python3.exe 
# -----------------------------------------------------------------------------
# Example: Test Feature Set via Python COM API
# 
# This sample demonstrates how to load and start the test modules and test 
# configurations via COM API using a Python script.
# The script uses the included PythonBasicEmpty.cfg configuration but the  
# wrapper class is working also with any other CANoe configuration containing   
# test modules and test configurations. 
# 
# Limitations:
#  - the script does not wait for test reports to be finished. If the test
#    reports are enabled, they may run in the background even after the test is 
#    finished
# -----------------------------------------------------------------------------
# Copyright (c) 2023 by Vector Informatik GmbH.  All rights reserved.
# -----------------------------------------------------------------------------
#
# Minor adaptions by Franz Regensburger (TH Ingolstadt) in order to make
# the script usable in a WSL2 container.
#

import time, sys, os, msvcrt
from win32com.client import *
from win32com.client.connect import *

def DoEvents():
    pythoncom.PumpWaitingMessages()
    time.sleep(.1)
def DoEventsUntil(cond):
    while not cond():
        DoEvents()

# use this helper function when waiting longer than 5s instead of time.sleep() to avoid "Server Busy" error
def waitsleep(sleeptime):
        t = 0
        while t < sleeptime:
            pythoncom.PumpWaitingMessages()
            time.sleep(1)
            t += 1

def wait_for_keycode(code):
   '''None Blocking version'''
   print("Press key '%c' to finish running test modules ..." % code)
   while True:
       if msvcrt.kbhit():
           key = msvcrt.getch()
           if key == chr(code).encode():
               break
       DoEvents()
           
class CanoeSync(object):
    """Wrapper class for CANoe Application object"""
    Started = False
    Stopped = False
    ConfigPath = ""
    def __init__(self):
        app = DispatchEx('CANoe.Application')    
        ver = app.Version
        print('Loaded CANoe version ', 
            ver.major, '.', 
            ver.minor, '.', 
            ver.Build, '...', sep='')
        self.App = app
        self.Measurement = app.Measurement
        WithEvents(self.App, CanoeApplicationEvents)
        WithEvents(self.App.Measurement, CanoeMeasurementEvents)

    def Running(self):
        return self.Measurement.Running
    def WaitForStart(self):
        return DoEventsUntil(lambda: CanoeSync.Started)
    def WaitForStop(self):
        return DoEventsUntil(lambda: CanoeSync.Stopped)

    def Load(self, scriptPath, cfgPath):
        # make sure current configuration has no modified flag
        self.App.Configuration.Modified = False
        ## current dir must point to the script file
        #cfg = os.path.dirname(os.path.realpath(__file__))
        # FABR: we set the absolute script path for the windows world, instead
        cfg = os.path.realpath(scriptPath)
        cfg = os.path.join (cfg, cfgPath)
        print('Opening: ', cfg)
        self.ConfigPath = os.path.dirname(cfg)
        print('ConfigPath: ', self.ConfigPath)
        self.App.Open(cfg)
        self.Configuration = self.App.Configuration
        # TestConfigs property to access test configurations
        self.TestConfigs = []
        # TestModules property to access test modules
        self.TestModules = [] 

    def FilterTestModules(self, tm, flist):
        if not flist:
            self.TestModules.append(CanoeTestModule(tm))
        else:
            if tm.Name in flist:
                print('\tselected test %s' % tm.Name)
                self.TestModules.append(CanoeTestModule(tm))
            else:
                pass


    def LoadTestSetup(self, testsetup, flist):
        self.TestSetup = self.App.Configuration.TestSetup
        path = os.path.join(self.ConfigPath, testsetup)
        print("path=%s" % path)
        testenv = self.TestSetup.TestEnvironments.Add(path)
        testenv = CastTo(testenv, "ITestEnvironment2")
        #self.TraverseTestItem(testenv, lambda tm: self.TestModules.append(CanoeTestModule(tm)))
        self.TraverseTestItem(testenv, self.FilterTestModules, flist)
    
    def LoadTestConfiguration(self, testcfgname, testunits):
        """ Adds a test configuration and initialize it with a list of existing test units """
        tc = self.App.Configuration.TestConfigurations.Add()
        print("testcfgname=%s" % testcfgname)
        tc.Name = testcfgname
        tus = CastTo(tc.TestUnits, "ITestUnits2")
        for tu in testunits:
            print(tu)
            tus.Add(tu)
        # append TestConfig tc to TestConfigs
        self.TestConfigs.append(CanoeTestConfiguration(tc))

    def Start(self): 
        if not self.Running():
            self.Measurement.Start()
            self.WaitForStart()

    def Stop(self):
        if self.Running():
            self.Measurement.Stop()
            self.WaitForStop()
       
    def RunTestModules(self):
        """ starts all test modules and waits for all of them to finish"""
        # start all test modules
        for tm in self.TestModules:
            tm.Start()
        # wait for test modules to stop
        while not all([not tm.Enabled or tm.IsDone() for tm in app.TestModules]):
            DoEvents()

    def ShowVerdictsOfTestModules(self):
        """ shows the verdicts of all test modules"""
        # wait for test modules to stop
        while not all([not tm.Enabled or tm.IsDone() for tm in app.TestModules]):
            DoEvents()
        # show verdicts of selected test modules 
        for tm in self.TestModules:
            print('%s : %s' % (tm.Name, str(tm.Verdict())))

    def GetVerdictOfTestModule(self, tname):
        """ yields the verdicts of a single test module"""
        # wait for test modules to stop
        while not all([not tm.Enabled or tm.IsDone() for tm in app.TestModules]):
            DoEvents()
        # search verdict n selected test module 
        for tm in self.TestModules:
            if tm.Name == tname:
                return tm.Verdict()
         
        # not found
        return 0

    def RunTestConfigs(self):
        """ starts all test configurations and waits for all of them to finish"""
        # start all test configurations
        for tc in self.TestConfigs:
            tc.Start()
        # wait for test modules to stop
        while not all([not tc.Enabled or tc.IsDone() for tc in app.TestConfigs]):
            DoEvents()

    def TraverseTestItem(self, parent, testf, flist):
        for test in parent.TestModules: 
            testf(test, flist)
        for folder in parent.Folders: 
            self.TraverseTestItem(folder, testf, flist)

class CanoeApplicationEvents(object):
    """Handler for CANoe Application events"""
    def OnOpen(self, FullName):
        print("Configuration: "+FullName+" is opened")
    def OnQuit(self):
        print("CANoe is quit")

class CanoeMeasurementEvents(object):
    """Handler for CANoe Measurement events"""
    def OnInit(self):
        print("< measurement init >")
    def OnStart(self): 
        CanoeSync.Started = True
        CanoeSync.Stopped = False
        print("< measurement started >")
    def OnStop(self): 
        CanoeSync.Started = False
        CanoeSync.Stopped = True
        print("< measurement stopped >")
    def OnExit(self):
        print("< measurement exit >")

class CanoeTestModule:
    """Wrapper class for CANoe TestModule object"""
    def __init__(self, tm):
        self.tm = tm
        self.Events = DispatchWithEvents(tm, CanoeTestEvents)
        self.Name = tm.Name
        self.Verdict = lambda: self.tm.Verdict
        self.IsDone = lambda: self.Events.stopped
        self.Enabled = tm.Enabled
    def Start(self):
        if self.tm.Enabled:
            self.tm.Start()
            self.Events.WaitForStart()

class CanoeTestConfiguration:
    """Wrapper class for a CANoe Test Configuration object"""
    def __init__(self, tc):        
        self.tc = tc
        self.Name = tc.Name
        self.Events = DispatchWithEvents(tc, CanoeTestEvents)
        self.IsDone = lambda: self.Events.stopped
        self.Enabled = tc.Enabled
    def Start(self):
        if self.tc.Enabled:
            self.tc.Start()
            self.Events.WaitForStart()

class CanoeTestEvents:
    """Utility class to handle the test events"""
    def __init__(self):
        self.started = False
        self.stopped = False
        self.WaitForStart = lambda: DoEventsUntil(lambda: self.started)
        self.WaitForStop = lambda: DoEventsUntil(lambda: self.stopped)
    def OnStart(self):
        self.started = True
        self.stopped = False        
        print("<", self.Name, " started >")
    def OnStop(self, reason):
        self.started = False
        self.stopped = True 
        print("<", self.Name, " stopped >")

# -----------------------------------------------------------------------------
# main
# -----------------------------------------------------------------------------

program_name = os.path.basename(sys.argv[0])
argv = sys.argv[1:]

# Additional command line paramaters are interpreted as names of tests
# Passing no additional parameters will pass an empty list to method
#  app.LoadTestSetup

if not (len(argv) == 1):
    print("ERROR: please provide the name of a single test as command line parameter")
    print("e.g.: %s EngineTest1" % program_name)
    print("FAILED")
    exit(1)

# Adapt the path for your environment
scriptPath = 'c:/Users/Public/Documents/Vector/CANoe/Sample Configurations 18.4.26/Programming/Python'

app = CanoeSync()

# load the sample configuration
app.Load(os.path.normpath(scriptPath), 'CANoeConfig/PythonBasicEmpty.cfg')

# add test modules to the configuration:
# using an empty filter list will select all tests

app.LoadTestSetup('TestEnvironments/Test_Environment.tse', argv)

# add a test configuration and a list of test units
# FABR: Disabled loading of test configurations
#app.LoadTestConfiguration('FABR_Test_Config1', ['TestConfiguration/EasyTest/EasyTest.vtuexe'])

# start the measurement
app.Start()    

# wait for a keypress
#print("Press any key to start running test modules ...")
#while not msvcrt.kbhit():
#    DoEvents()

# run the test modules
app.RunTestModules()

# run the test configurations
# FABR: Disabled running of test configurations
#app.RunTestConfigs()

# wait for a keypress of character 'e'
# Added by FABR
#wait_for_keycode(101)

app.ShowVerdictsOfTestModules()

# Get verdict of the single test that we exeuted
verdict = app.GetVerdictOfTestModule(argv[0])

# stop the measurement
app.Stop()
waitsleep(2)

# Report final verdict to caller 
# Added by FABR
if verdict == 1:
    print("PASSED")
else:
    if verdict == 2:
        print("FAILED")
    else:
        print("UNDEF")

