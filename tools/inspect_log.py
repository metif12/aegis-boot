import sys
d = open(sys.argv[1], 'rb').read()
marker = sys.argv[2].encode() if len(sys.argv) > 2 else b'starting Boot0001'
i = d.find(marker)
print(repr(d[i:i + 320]))
