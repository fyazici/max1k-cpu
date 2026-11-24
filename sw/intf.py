import serial
from pynput import keyboard

import tkinter as tk

ser = serial.Serial(port="COM5", baudrate=6_000_000, timeout=1)

def on_key_press(event):
  global ser
  ser.write(event.char.lower().encode("ascii"))
  print(f"KEYDOWN Char: {event.char} | Keysym: {event.keysym} | Keycode: {event.keycode}")

def on_key_release(event):
  ser.write(event.char.upper().encode("ascii"))
  print(f"KEYUP Char: {event.char} | Keysym: {event.keysym} | Keycode: {event.keycode}")

root = tk.Tk()
root.title("Key Event Example")

# Bind any key press to the main window
root.bind("<KeyPress>", on_key_press)
root.bind("<KeyRelease>", on_key_release)

root.mainloop()
