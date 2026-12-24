asciiTable = [11 for x in range(128)]

# 0 for space /
# 1 for digit /
# 2 for letter /
# 3 for other symbol /
# 4 for double speech marks /
# 5 for single speech marks /
# 6 for dot /
# 7 for carriage return /
# 8 for line feed /
# 9 for slash /
# 10 for underscore /
# 11 for invalid character in rax /
# 12 for tab /

for i in range(48, 58):
    asciiTable[i] = 1

for i in range(65, 91):
    asciiTable[i] = 2

for i in range(97, 123):
    asciiTable[i] = 2

for i in range(33, 46):
    asciiTable[i] = 3

for i in range(58, 65):
    asciiTable[i] = 3

for i in range(91, 97):
    asciiTable[i] = 3

for i in range(123, 127):
    asciiTable[i] = 3

asciiTable[9] = 12
asciiTable[10] = 8
asciiTable[13] = 7
asciiTable[32] = 0
asciiTable[34] = 4
asciiTable[39] = 5
asciiTable[46] = 6
asciiTable[47] = 9
asciiTable[95] = 10

print(f"""GetASCIIType:
        ascii_lookup:
            db {str(asciiTable).replace('[', '').replace(']', '')}""")