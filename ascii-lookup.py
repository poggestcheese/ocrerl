asciiTable = ['TOKEN_NONE' for x in range(128)]

"""TOKEN_NONE equ 0x00
TOKEN_IDENTIFIER equ 0x01
TOKEN_STRING equ 0x02
TOKEN_INTEGER equ 0x03
TOKEN_FLOAT equ 0x04
TOKEN_NEWLINE equ 0x05
TOKEN_SYMBOL equ 0x06
TOKEN_COMMENT equ 0x07
TOKEN_INDENT equ 0x08
TOKEN_DEDENT equ 0x09
TOKEN_ENDOFFILE equ 0x0A"""

# look at start characters only

# symbol
for i in range(ord('!'), ord('0')):
    asciiTable[i] = 'TOKEN_SYMBOL'
for i in range(ord(':'), ord('A')):
    asciiTable[i] = 'TOKEN_SYMBOL'
for i in range(ord('['), ord('a')):
    asciiTable[i] = 'TOKEN_SYMBOL'
for i in range(ord('{'), 127):
    asciiTable[i] = 'TOKEN_SYMBOL'

# identifier - underscore or letter
asciiTable[ord('_')] = 'TOKEN_IDENTIFIER'
for i in range(ord('A'), ord('Z') + 1):
    asciiTable[i] = 'TOKEN_IDENTIFIER'
for i in range(ord('a'), ord('z') + 1):
    asciiTable[i] = 'TOKEN_IDENTIFIER'

# string - double or single speech mark
asciiTable[ord('"')] = 'TOKEN_STRING'
asciiTable[ord("'")] = 'TOKEN_STRING'

# integer - digit
for i in range(ord('0'), ord('9') + 1):
    asciiTable[i] = 'TOKEN_INTEGER'

# float - dot
asciiTable[ord('.')] = 'TOKEN_FLOAT'

# newline - lf
asciiTable[10] = 'TOKEN_NEWLINE'

# comment - slash
asciiTable[ord('/')] = 'TOKEN_COMMENT'

# indent and dedent - tab
asciiTable[9] = 'TOKEN_INDENT'

print(f""".ascii_lookup:
    db {str(asciiTable).replace('[', '').replace(']', '').replace("'", '')}""")