[org 0x0100]
jmp start

dropOn: dw 0,0,0,0
dropX: dw 0,0,0,0
dropY: dw 0,0,0,0
dropType: dw 0,0,0,0
fallCount: dw 0
shapeTable: dw coin5, coin10, gem, bomb
ss
seed: dw 1
bandStart: dw 0,20,40,60
typeTable: dw 0,0,0,0,1,1,1,2,3,3

points: dw 5,10,15
bombHit: dw 0

score: dw 0
oldkbisr: dd 0
oldtimerisr: dd 0
tickcount: dw 0

leftKey: dw 0
rightKey: dw 0
enterKey: dw 0

playerX: dw 38

lastTick: dw 0

blank: dw 0x0720, 0x0720, 0x0720
       dw 0x0720, 0x0720, 0x0720
       dw 0x0720, 0x0720, 0x0720

; objects (3x3 cells)
coin5: dw 0x60DF, 0x76DF, 0x60DF
       dw 0x66DF, 0x67DF, 0x66DF
       dw 0x00DF, 0x06DF, 0x00DF

coin10: dw 0x60DF, 0x6EDF, 0x60DF
        dw 0x6EDF, 0x6FDF, 0x6EDF
        dw 0x0EDF, 0x6EDF, 0x0EDF

gem: dw 0x00DF, 0x3BDF, 0x00DF
     dw 0x3BDF, 0x3FDF, 0x3BDF
     dw 0x00DF, 0x3BDF, 0x00DF

bomb: dw 0x00DF, 0x7EDF, 0x00DF
      dw 0x4CDF, 0x4FDF, 0x4CDF
      dw 0x0CDF, 0x4CDF, 0x0CDF

bucket: dw 0x2ADF, 0x00DF, 0x2ADF
        dw 0x2ADF, 0x00DF, 0x2ADF
        dw 0x2ADF, 0x2ADF, 0x2ADF

; strings
title: db 'C A T C H   &   S C O R E',0
text5: db '=  5 points',0
text10: db '= 10 points',0
text15: db '= 15 points',0
textBomb: db '= GAME OVER (avoid it!)',0
textMove1: db 'Move the bucket with',0
textMove2: db 'the LEFT / RIGHT arrow keys',0
textTime2: db 'Game time : 2 minutes',0
textEnter: db 'Press Enter to Start',0
textTime: db 'Time:',0
textScore: db 'Score:',0
textOver: db 'G A M E   O V E R',0
textFinal: db 'Final Score:',0
textExit: db 'Press Enter to exit',0

start:
xor ax,ax
mov es,ax
mov ax,[es:9*4]
mov [oldkbisr],ax
mov ax,[es:9*4+2]
mov [oldkbisr+2],ax
cli
mov word[es:9*4],kbisr
mov word[es:9*4+2],cs
sti

xor ax,ax
mov es,ax
mov ax,[es:8*4]
mov [oldtimerisr],ax
mov ax,[es:8*4+2]
mov [oldtimerisr+2],ax
cli
mov word[es:8*4],timer
mov word[es:8*4+2],cs
sti

mov word[enterKey],0

call startScreen
startWait:
cmp word[enterKey],1
jne startWait
mov word[enterKey],0
call gameScreen
mov word[enterKey],0
mov ax,[tickcount]
mov [seed],ax
mov word[tickcount],0
mov word[lastTick],0
mov word[fallCount],0

gameLoop:
mov ax,[tickcount]
cmp ax,[lastTick]
je gameLoop
mov [lastTick],ax
cmp ax,384
jb gameGo
jmp gameDone

gameGo:
call eraseDrops
call drawTime

push word [playerX]
mov ax,22
push ax
mov ax,blank
push ax
call drawObj

mov ax,[playerX]
cmp word[leftKey],1
jne checkRight
cmp ax,2
jb leftEdge
sub ax,2
jmp checkRight
leftEdge:
mov ax,0
checkRight:
cmp word[rightKey],1
jne saveX
add ax,2
cmp ax,77
jbe saveX
mov ax,77
saveX:
mov [playerX],ax
inc word[fallCount]
cmp word[fallCount],3
jb skipFall
mov word[fallCount],0
call moveDrops
call spawnDrops
skipFall:
call checkCatch
cmp word[bombHit],1
jne noBomb
jmp gameDone

noBomb:
call drawDrops
push word [playerX]
mov ax,22
push ax
mov ax,bucket
push ax
call drawObj
call drawScore
jmp gameLoop

gameDone:
mov word[enterKey],0
call endScreen
endWait:
cmp word[enterKey],1
jne endWait
xor ax,ax
mov es,ax
mov ax,[oldkbisr]
mov bx,[oldkbisr+2]
cli
mov [es:9*4],ax
mov [es:9*4+2],bx
sti
xor ax,ax
mov es,ax
mov ax,[oldtimerisr]
mov bx,[oldtimerisr+2]
cli
mov [es:8*4],ax
mov [es:8*4+2],bx
sti

mov ax,0x4c00
int 0x21

; draws a 3x3 object on the screen
; takes x, y and the address of the object
drawObj:
push bp
mov bp,sp
push ax
push es
push di
push cx
push bx
push si
mov ax,0xb800
mov es,ax
mov bx,3

mov al,80
mul byte[bp+6]
add ax,[bp+8]
shl ax,1
mov di,ax
mov si,[bp+4]
outerLoop:
mov cx,3
cld
nextChar:
movsw
loop nextChar

add di,160
sub di,6			
dec bx
jnz outerLoop

pop si
pop bx
pop cx
pop di
pop es
pop ax
pop bp
ret 6

; clears the whole screen
clrscr:
push bp
mov bp,sp
push ax
push es
push di
push cx
mov ax,0xb800
mov es,ax
mov ax,0x0720
mov cx,2000
xor di,di
cld
rep stosw
pop cx
pop di
pop es
pop ax
pop bp
ret

; prints a string that ends with 0
; takes x, y, attribute and the address of the string
printStr:
push bp
mov bp,sp
push es
push ax
push cx
push si
push di
push ds
pop es
mov di,[bp+4]
mov cx,0xffff
xor al,al
repne scasb
mov ax,0xffff
sub ax,cx
dec ax				
jz strExit
mov cx,ax
mov ax,0xb800
mov es,ax
mov al,80
mul byte[bp+8]
add ax,[bp+10]
shl ax,1
mov di,ax
mov si,[bp+4]
mov ah,[bp+6]
cld
strNext:
lodsb
stosw
loop strNext
strExit:
pop di
pop si
pop cx
pop ax
pop es
pop bp
ret 8

; prints a number in decimal
; takes x, y, attribute and the number
printNum:
push bp
mov bp,sp
push es
push ax
push bx
push cx
push dx
push di
mov ax,0xb800
mov es,ax
mov al,80
mul byte[bp+8]
add ax,[bp+10]
shl ax,1
mov di,ax
mov ax,[bp+4]
mov bx,10
mov cx,0
numDigit:
mov dx,0
div bx
add dl,0x30
push dx
inc cx
cmp ax,0
jnz numDigit
numPrint:
pop dx
mov dh,[bp+6]
mov [es:di],dx
add di,2
loop numPrint
mov word [es:di],0x0720		
pop di
pop dx
pop cx
pop bx
pop ax
pop es
pop bp
ret 8

; shows the score at the top right
drawScore:
push ax
mov ax,74
push ax
mov ax,0
push ax
mov ax,0x0F
push ax
push word [score]
call printNum
pop ax
ret

; Start screen
startScreen:
push ax
call clrscr
mov ax,28
push ax
mov ax,2
push ax
mov ax,0x0E
push ax
mov ax,title
push ax
call printStr

mov ax,22
push ax
mov ax,6
push ax
mov ax,coin5
push ax
call drawObj
mov ax,27
push ax
mov ax,7
push ax
mov ax,0x07
push ax
mov ax,text5
push ax
call printStr

mov ax,22
push ax
mov ax,9
push ax
mov ax,coin10
push ax
call drawObj
mov ax,27
push ax
mov ax,10
push ax
mov ax,0x07
push ax
mov ax,text10
push ax
call printStr

mov ax,22
push ax
mov ax,12
push ax
mov ax,gem
push ax
call drawObj
mov ax,27
push ax
mov ax,13
push ax
mov ax,0x07
push ax
mov ax,text15
push ax
call printStr

mov ax,22
push ax
mov ax,15
push ax
mov ax,bomb
push ax
call drawObj
mov ax,27
push ax
mov ax,16
push ax
mov ax,0x0C
push ax
mov ax,textBomb
push ax
call printStr

mov ax,58
push ax
mov ax,6
push ax
mov ax,bucket
push ax
call drawObj
mov ax,50
push ax
mov ax,11
push ax
mov ax,0x07
push ax
mov ax,textMove1
push ax
call printStr
mov ax,50
push ax
mov ax,12
push ax
mov ax,0x07
push ax
mov ax,textMove2
push ax
call printStr
mov ax,50
push ax
mov ax,14
push ax
mov ax,0x07
push ax
mov ax,textTime2
push ax
call printStr

mov ax,30
push ax
mov ax,20
push ax
mov ax,0x0A
push ax
mov ax,textEnter
push ax
call printStr
pop ax
ret

; The game screen
gameScreen:
push ax
call clrscr
mov ax,1
push ax
mov ax,0
push ax
mov ax,0x0E
push ax
mov ax,textTime
push ax
call printStr
mov ax,67
push ax
mov ax,0
push ax
mov ax,0x0E
push ax
mov ax,textScore
push ax
call printStr
call drawScore
mov ax,7
push ax
mov ax,0
push ax
mov ax,0x0F
push ax
mov ax,120
push ax
call printNum

push word[playerX]
mov ax,22
push ax
mov ax,bucket
push ax
call drawObj
pop ax
ret

;End screen
endScreen:
push ax
call clrscr
mov ax,31
push ax
mov ax,10
push ax
mov ax,0x0C
push ax
mov ax,textOver
push ax
call printStr
mov ax,31
push ax
mov ax,12
push ax
mov ax,0x0F
push ax
mov ax,textFinal
push ax
call printStr
mov ax,44
push ax
mov ax,12
push ax
mov ax,0x0E
push ax
push word [score]
call printNum
mov ax,31
push ax
mov ax,16
push ax
mov ax,0x07
push ax
mov ax,textExit
push ax
call printStr
pop ax
ret

timer:
inc word[cs:tickcount]
jmp far[cs:oldtimerisr]

kbisr:
push ax
in al,0x60

cmp al,0x4B
je leftPressed
cmp al,0xCB
je leftReleased
cmp al,0x4D
je rightPressed
cmp al,0xCD
je rightReleased
cmp al,0x1C
je enterPressed
jmp kbDone

leftPressed:
mov word [cs:leftKey],1
jmp kbDone
leftReleased:
mov word [cs:leftKey],0
jmp kbDone
rightPressed:
mov word [cs:rightKey],1
jmp kbDone
rightReleased:
mov word [cs:rightKey],0
jmp kbDone
enterPressed:
mov word [cs:enterKey],1

kbDone:
mov al,0x20
out 0x20,al
pop ax
iret

; shows the seconds left at the top left
drawTime:
push ax
push bx
push dx
mov ax,[tickcount]
mov bx,5
mul bx
mov bx,91
div bx
mov bx,20
sub bx,ax
mov ax,7
push ax
mov ax,0
push ax
mov ax,0x0F
push ax
push bx
call printNum
pop dx
pop bx
pop ax
ret


; erases every falling object
eraseDrops:
push ax
push bx
mov bx,0
eraseNext:
cmp word[dropOn+bx],0
je eraseSkip
push word[dropX+bx]
push word[dropY+bx]
mov ax,blank
push ax
call drawObj
eraseSkip:
add bx,2
cmp bx,8
jne eraseNext
pop bx
pop ax
ret

; draws every falling object
drawDrops:
push ax
push bx
push si
mov bx,0
drawNext:
cmp word[dropOn+bx],0
je drawSkip
mov si,[dropType+bx]
shl si,1
push word[dropX+bx]
push word[dropY+bx]
push word[shapeTable+si]
call drawObj
drawSkip:
add bx,2
cmp bx,8
jne drawNext
pop si
pop bx
pop ax
ret

; moves every falling object one row down
moveDrops:
push bx
mov bx,0
moveNext:
cmp word[dropOn+bx],0
je moveSkip
inc word[dropY+bx]
cmp word[dropY+bx],23
jb moveSkip
mov word[dropOn+bx],0
moveSkip:
add bx,2
cmp bx,8
jne moveNext
pop bx
ret

; gives a random number from 0 to cx-1 in ax
random:
push dx
mov ax,[seed]
mov dx,25173
mul dx
add ax,13849
mov [seed],ax
mov al,ah
mov ah,0
mov dx,0
div cx
mov ax,dx
pop dx
ret

; puts a new object at the top in every empty slot, sometimes
spawnDrops:
push ax
push bx
push cx
push si
mov bx,0
spawnNext:
cmp word[dropOn+bx],0
jne spawnSkip
mov cx,3
call random
cmp ax,0
jne spawnSkip
mov cx,18
call random
add ax,[bandStart+bx]
mov [dropX+bx],ax
mov word[dropY+bx],2
mov cx,10
call random
mov si,ax
shl si,1
mov ax,[typeTable+si]
mov [dropType+bx],ax
mov word[dropOn+bx],1
spawnSkip:
add bx,2
cmp bx,8
jne spawnNext
pop si
pop cx
pop bx
pop ax
ret

; checks every falling object against the bucket
; adds the points of a caught object, sets bombHit if it was a bomb
checkCatch:
push ax
push bx
push si
mov bx,0
catchNext:
cmp word[dropOn+bx],0
je catchSkip
cmp word[dropY+bx],20
jb catchSkip
mov ax,[dropX+bx]
add ax,2
cmp ax,[playerX]
jb catchSkip
mov ax,[playerX]
add ax,2
cmp ax,[dropX+bx]
jb catchSkip
mov si,[dropType+bx]
cmp si,3
je catchBomb
shl si,1
mov ax,[points+si]
add [score],ax
mov word[dropOn+bx],0
jmp catchSkip
catchBomb:
mov word[bombHit],1
catchSkip:
add bx,2
cmp bx,8
jne catchNext
pop si
pop bx
pop ax
ret
