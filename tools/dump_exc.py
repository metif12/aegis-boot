import sys
d = open(sys.argv[1], 'rb').read()
i = d.find(b'!!!! X64')
print(d[i:i + 1000].decode(errors='replace'))
