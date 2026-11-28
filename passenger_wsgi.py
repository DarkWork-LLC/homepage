"""WSGI entry point for Namecheap (Phusion Passenger) hosting deployment."""

import sys
import os

# Add root and src directory to Python path
ROOT_DIR = os.path.dirname(os.path.abspath(__file__))
SRC_DIR = os.path.join(ROOT_DIR, 'src')

if ROOT_DIR not in sys.path:
    sys.path.insert(0, ROOT_DIR)

if SRC_DIR not in sys.path:
    sys.path.insert(0, SRC_DIR)

from app import app as application
