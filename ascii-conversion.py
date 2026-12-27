a = input('Enter phrase: ')
b = [str(ord(x)) for x in a]
print(''.join(b))