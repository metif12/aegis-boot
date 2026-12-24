import sys
d = open(sys.argv[1], 'rb').read()
i = d.find(b'starting Boot0001')
print(repr(d[i:i + 260]))
