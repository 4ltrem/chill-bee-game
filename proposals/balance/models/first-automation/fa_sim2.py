"""Variant runner: python -I fa_sim2.py motor_s_bucket motor autosell longfork scraper"""
import sys, runpy, os
here = os.path.dirname(os.path.abspath(__file__))
motor_s = float(sys.argv[1])
sys.argv = [sys.argv[0]] + sys.argv[2:]
ns = runpy.run_path(os.path.join(here, 'fa_sim.py'), run_name='lib')
ns['run'].__globals__['MOTOR_S_BUCKET'] = motor_s
ns['run']()
