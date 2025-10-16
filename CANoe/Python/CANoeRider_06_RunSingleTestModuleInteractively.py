#!/home/llocal/bin/python3.exe -i
# -----------------------------------------------------------------------------
# This example is based on the code of the sample program
#   Vector/CANoe/Sample\ Configurations\ 18.4.26/Programming/Python/RunAllTests.py
# from the CANoe distribution version 18.4.2
# -----------------------------------------------------------------------------
# Copyright (c) 2023 by Vector Informatik GmbH.  All rights reserved.
# -----------------------------------------------------------------------------
#
# Example: Run a single CANoe test module via COM API; interactive mode
#
# Run like this
# ./CANoeRider_06_RunSingleTestModuleInteractively.py EngineTest1
# ./CANoeRider_06_RunSingleTestModuleInteractively.py HazardLight
#
# Minor adaptions by Franz Regensburger (TH Ingolstadt) in order to make
# the script usable in a WSL2 container.
#

import time, os, msvcrt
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

class CanoeSync(object):
    """Wrapper class for CANoe Application object"""
    Started = False
    Stopped = False
    Quited = False
    ConfigLoaded = False
    ConfigPath = ""
    def __init__(self):
        print('Dispatching application CANoe; please be patient...')
        app = DispatchEx('CANoe.Application')    
        ver = app.Version
        print('Loaded CANoe version ', 
            ver.major, '.', 
            ver.minor, '.', 
            ver.Build, '...', sep='')

        self.Started = True
        self.App = app
        self.Measurement = app.Measurement
        WithEvents(self.App, CanoeApplicationEvents)
        WithEvents(self.App.Measurement, CanoeMeasurementEvents)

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
        self.ConfigLoaded = True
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

    def AddTestEnvironment(self, testsetup, flist):
        self.TestSetup = self.App.Configuration.TestSetup
        path = os.path.join(self.ConfigPath, testsetup)
        print("path=%s" % path)
        testenv = self.TestSetup.TestEnvironments.Add(path)
        testenv = CastTo(testenv, "ITestEnvironment2")
        #self.TraverseTestItem(testenv, lambda tm: self.TestModules.append(CanoeTestModule(tm)))
        self.TraverseTestItem(testenv, self.FilterTestModules, flist)

    def TraverseTestItem(self, parent, testf, flist):
        for test in parent.TestModules:
            testf(test, flist)
        for folder in parent.Folders:
            self.TraverseTestItem(folder, testf, flist)


    def Running(self):
        return self.Measurement.Running
    def WaitForStart(self):
        return DoEventsUntil(lambda: CanoeSync.Started)
    def WaitForStop(self):
        return DoEventsUntil(lambda: CanoeSync.Stopped)
    def WaitForQuit(self):
        return DoEventsUntil(lambda: CanoeSync.Quited)


    def Start(self):
        if not self.Running():
            self.Measurement.Start()
            self.WaitForStart()

    def Stop(self):
        if self.Running():
            self.Measurement.Stop()
            self.WaitForStop()
            self.App.Configuration.Modified = False

    def Quit(self):
        self.App.Application.Quit()
        self.WaitForQuit()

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


class CanoeApplicationEvents(object):
    """Handler for CANoe Application events"""
    def OnOpen(self, FullName):
        print("Configuration: "+FullName+" is opened")
    def OnQuit(self):
        CanoeSync.Quited = True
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
#  app.AddTestEnvironment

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

# add test modules to the configuration
app.AddTestEnvironment('TestEnvironments/Test_Environment.tse', argv)

# start the measurement
app.Start()    

#
# Run the following commands interactively from the Pythen REPL
#

# run the test modules
# --> app.RunTestModules()

# --> app.ShowVerdictsOfTestModules()

# stop the measurement without saving the configuration
# --> app.Stop()

# quit the CANoe application

# --> app.Quit()

# --> del app

# Leave the REPL via ^Z then ENTER

