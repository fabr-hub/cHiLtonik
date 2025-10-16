#!/home/llocal/bin/python3.exe 
# -----------------------------------------------------------------------------
# This example is based on the code of the sample program
#   Vector/CANoe/Sample\ Configurations\ 18.4.26/Programming/Python/RunAllTests.py
# from the CANoe distribution version 18.4.2
# -----------------------------------------------------------------------------
# Copyright (c) 2023 by Vector Informatik GmbH.  All rights reserved.
# -----------------------------------------------------------------------------
#
# Example: Load CANoe configuration via COM API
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
        WithEvents(self.App, CanoeApplicationEvents)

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
        self.ConfigLoaded = True
        self.App.Open(cfg)
        self.Configuration = self.App.Configuration
        # TestConfigs property to access test configurations
        self.TestConfigs = []
        # TestModules property to access test modules
        self.TestModules = []


class CanoeApplicationEvents(object):
    """Handler for CANoe Application events"""
    def OnOpen(self, FullName):
        print("Configuration: "+FullName+" is opened")
    def OnQuit(self):
        print("CANoe is quit")


# -----------------------------------------------------------------------------
# main
# -----------------------------------------------------------------------------

# Adapt the path for your environment
scriptPath = 'c:/Users/Public/Documents/Vector/CANoe/Sample Configurations 18.4.26/Programming/Python'

app = CanoeSync()

# load the sample configuration
app.Load(os.path.normpath(scriptPath), 'CANoeConfig/PythonBasicEmpty.cfg')


if app.ConfigLoaded:
    print("PASSED")
else:
    print("FAILED")


