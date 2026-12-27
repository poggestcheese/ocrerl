a = input('Enter phrase: ')
b = [f'{ord(x):08b}' for x in a]
print(''.join(b))