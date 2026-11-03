f = open("vga.mif", "w")
f.write("DEPTH = 65536;\n")
f.write("WIDTH = 32;\n")
f.write("ADDRESS_RADIX = HEX;\n")
f.write("DATA_RADIX = HEX;\n")
f.write("CONTENT BEGIN\n")
for i in range(2**16):
  v = i // 80;
  f.write(f"{i:x} : {v:02x}{v:02x}{v:02x}{v:02x};\n")
f.write("END;\n")