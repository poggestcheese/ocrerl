# OCR Exam Reference Language Interpreter
> An interpreter for OCR's Exam Reference Language used to write the syntax of code in their GCSE and A-Level exams, built with NASM (Netwide Assembler) syntax for x86-64 architecture on Windows; my third Assembly project.

Welcome! This (will be) an interpreter for OCR ERL, fully built with Assembly, specifically NASM syntax for x64 architecture systems on Windows. It runs purely within the console and relies purely on Win64 API calls, meaning there are no external C/C++ modules used.

No AI was used to directly write any code, or this README, and was purely used for the purposes of researching NASM syntax / conventional compiler algorithms whilst I got to grips with Assembly.

## Getting Started
See below for steps on running the interpreter.

### Minimum Hardware Requirements
- Must be running Windows 10 or newer (it probably work on older windows too, idk havent tested before)

### Prerequisites
There are no prerequisites to run this program. Use the binaries provided in the release.
(Details for building from source to come.)

### Usage
In PowerShell, run the following command to run any file containing ERL code. Replace `my-file.erl` with the filepath if it's not in the same folder.
```bash
ocrerl.exe my-file.erl
```

![An image of what it looks like to run the program with `short-sample.erl`.](./usage.png)

## Features
- Lexer - Converts any file input into tokens, which are shown and outputted to console (for the sake of this being an MVP). Any invalid symbols are ignored by the lexer.
- Parser - Parses the generated tokens and forms an AST from them, using mutual recursion.
- Some basic error handling - some syntax errors can be detected and outputted to console, for example unexpected tokens or unclosed strings.

## Shortcomings
- The program cannot execute anything! So far it only converts code into tokens and generates an AST from them, which you can see outputted to the console. **This is what I have been creating for this week on Terra, I have created an output function for the AST for both debugging purposes and to make this an MVP.**
- Float tokens can cause the parser to crash, as I haven't implemented these yet.
- Any mathematical expression involving two or more numbers doesn't work.
- Special identifiers such as `if` and `for` are currently read as normal variables by the parser.
- A maximum number of 8 arguments are allowed per function
- A function call with no arguments doesn't work
- Line numbers etc inside error messages are marked with [tbc] for now

If you want to see what the syntax for ERL is like, check out this guide from OCR themselves: https://www.ocr.org.uk/Images/260952-pseudocode-guide.pdf

**Advice for Terra Reviewer: Run short-sample.erl from the release to test that it works. If you want, you can create any code that is a simple mathematical expression e.g. 2 * 5 and it should also work fine. Variables/functions also work to be parsed, even though I haven't added assignments yet. For example, you can put print(1+1) and that should work too.**

**If you feel my MVP is not extensive enough, it would be kind of you to return my ship for changes and I can implement more evidence of my work. Same goes for if you find some edge cases where my compiler doesn't work.**

## Examples
Given the following source file:
`foo.erl`
```
1+1
```
Run the compiler:
```bash
ocrerl.exe foo.erl
```
Expected output:
```
[TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_ENDOFFILE]
[NODE_INT] [NODE_INT] [NODE_ADD]
```

Given another source file:
`bar.erl`
```
// Hello World!
print("Hello World!")
```
Run the compiler:
```bash
ocrerl.exe bar.erl
```
Expected output:
```
[TOKEN_COMMENT] [TOKEN_NEWLINE] [TOKEN_IDENTIFIER] [TOKEN_SYMBOL] [TOKEN_STRING] [TOKEN_SYMBOL] [TOKEN_ENDOFFILE]
[NODE_VAR] [NODE_STR] [NODE_CALL]
```