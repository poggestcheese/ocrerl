// Note to reviewer: this doesn't work, my ambition is for this to compile one day!

// Hello World!
array myArray[9]
myArray = [7,3,6,7,5,3,2,3,6]
array checked[9,2]
checked = [[-1,0],[-1,0],[-1,0],[-1,0],[-1,0],[-1,0],[-1,0],[-1,0],[-1,0]]
numbersFound = 0
for x = 0 to myArray.length - 1
    found = false
    for y = 0 to checked.length - 1
        if checked[y,0] == myArray[x] then
            checked[y,1] = checked[y,1] + 1
            found = true
        endif
    next y
    if found == false then
        checked[numbersFound,0] = myArray[x]
        checked[numbersFound,1] += 1
        numbersFound = numbersFound + 1
    endif
next x