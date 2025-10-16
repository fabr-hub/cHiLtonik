#!/home/llocal/bin/python3.exe 
# -----------------------------------------------------------------------------
# This example is based on the code of the sample program
#   Vector/CANoe/Sample\ Configurations\ 18.4.26/Programming/Python/RunAllTests.py
# from the CANoe distribution version 18.4.2
# -----------------------------------------------------------------------------
# Copyright (c) 2023 by Vector Informatik GmbH.  All rights reserved.
# -----------------------------------------------------------------------------
#
# Example: Start CANoe application via COM API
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
    ConfigPath = ""
    def __init__(self):
        print('Dispatching application CANoe; please be patient...')
        app = DispatchEx('CANoe.Application')    
        ver = app.Version
        print('Loaded CANoe version ', 
            ver.major, '.', 
            ver.minor, '.', 
            ver.Build, '...', sep='')
    Started = True


# -----------------------------------------------------------------------------
# main
# -----------------------------------------------------------------------------

# Adapt the path for your environment
scriptPath = 'c:/Users/Public/Documents/Vector/CANoe/Sample Configurations 18.4.26/Programming/Python'

app = CanoeSync()

if app.Started:
    print("PASSED")
else:
    print("FAILED")


