{$M 10000, 0, 10000}
{$A+,B-,D-,E+,F-,G+,I+,L-,N+,O-,P+,Q-,R-,S-,T-,V-,X+}
program LevelEditor;

uses Crt, Dos, VAS, Sprites, Keyboard, Misc;

type LevelType = record
       Map             : array[0..200, 0..11] of Word;
       Setting         : array[0..200, 0..11] of Byte;
       BackgroundColor : Byte;
     end;

const Beta       : Boolean = False;
      SpriteNums : array[0..195] of Word = (000, 001, 002, 003, 004, 005, 006, 007,
                                            008, 009, 010, 011, 012, 013, 014, 015,
                                            016, 017, 018, 019, 020, 021, 022, 023,
                                            024, 025, 026, 027, 028, 029, 030, 031,
                                            032, 033, 034, 035, 036, 037, 038, 039,
                                            040, 041, 042, 043, 044, 045, 046, 047,
                                            048, 049, 050, 051, 052, 053, 054, 055,
                                            059, 060, 061, 062, 063, 067, 071, 075,
                                            079, 083, 087, 091, 095, 099, 103, 107,
                                            111, 115, 119, 123, 124, 125, 126, 127,
                                            128, 129, 130, 131, 132, 133, 134, 135,
                                            136, 137, 138, 139, 140, 141, 142, 143,
                                            144, 145, 146, 147, 148, 149, 150, 151,
                                            152, 153, 154, 155, 156, 157, 158, 159,
                                            160, 161, 162, 163, 164, 165, 166, 167,
                                            168, 169, 170, 171, 172, 173, 174, 175,
                                            176, 177, 178, 179, 180, 181, 182, 183,
                                            184, 185, 186, 187, 188, 189, 190, 191,
                                            192, 193, 194, 195, 196, 197, 198, 199,
                                            200, 201, 202, 203, 204, 205, 206, 207,
                                            208, 209, 210, 211, 212, 213, 214, 215,
                                            216, 217, 218, 219, 220, 221, 222, 223,
                                            224, 225, 226, 227, 228, 229, 247, 283,
                                            287, 291, 295, 303, 307, 311, 315, 323,
                                            327, 331, 343, 351);
      SettingNames      : array[0..4] of String = ('Wall', 'Kill', 'Background', 'Climb', 'Collect');
      WallStart         =   0;
      KillStart         =  75;
      BkgrStart         = 124;
      ClimbStart        = 185;
      CollectStart      = 198;
      Wall              =   0;
      Kill              =   1;
      Bkgr              =   2;
      Climb             =   3;
      Collect           =   4;

var Level            : LevelType;
    MapX             : Integer;
    Ch               : Char;
    CursorX, CursorY,
    ActiveSprite     : Word;
    Quit, Saved      : Boolean;
    LevelNum         : Byte;
    Palette          : Word;
    OldSetting,
    OldActiveSprite  : Word;
    OldInt8          : procedure;
    KeyDelay         : Byte;
    i                : Word;

procedure MissingFile(Name : String);
begin
  StandardVideoMode($03);
  Write(#7);
  WriteLn('File "', Name, '" is corrupted or missing!!!');
  WriteLn;
  WriteLn('Press any key to reboot...');
  repeat until Port[$60] < $80;
  MemW[$0040:$0072] := $1234;
  if Mem[$F000:$FEEE] = $FC then
    Inline($B0/$FE/$BA/$64/$00/$EE/$FE);
  Inline($EA/$00/$00/$FF/$FF);
end;

function MemAlloc(Size : Word) : Word; assembler;
asm
         mov       ah, 48h
         mov       bx, Size
         add       bx, 15
         shr       bx, 4
         int       21h
end;

function DeAlloc(Segm : Word) : Boolean; assembler;
asm
         mov       ax, Segm
         mov       es, ax
         mov       ah, 49h
         int       21h
         rcl       al, 1
end;

procedure NewInt8; interrupt;
begin
  if KeyDelay < 3 then Inc(KeyDelay);
  Inline($9C);
  OldInt8;
end;

procedure TransferBackgrounds;
var P        : Pointer;
    Desc     : String[8];
    Count, i,
    j, a,
    X, Y     : Word;
    Size     : array[0..362] of Word;
    Offs     : LongInt;
    Segm     : Word;
    f        : file;
begin
  WriteNText(67, 30, 178, 255, 'FERRIS - THE WANDERER');
  Rect(62, 28, 178, 11, 176);
  WriteNText(15, 80, 176, 255, 'Initializing editor...please stand by!');
  Rect(68, 100, 184, 10, 15);
  WriteNText(68, 112, 3, 0, '0%');
  WriteNText(147, 112, 3, 0, '50%');
  WriteNText(230, 112, 3, 0, '100%');
  WriteNText(36, 192, 3, 255, 'Copyright (c) 1993 by MEGAHACK');
  X := 1; Y := 201;
  j := 0;
  Assign(f, 'FERRIS.SPR');
  {$I-} Reset(f, 1); {$I+}
  if IOResult <> 0 then MissingFile('FERRIS.SPR');
  Mem[Seg(Desc):Ofs(Desc)] := 8;
  BlockRead(f, Mem[Seg(Desc):Ofs(Desc)+1], 8);
  BlockRead(f, Count, 2);
  Offs := Count shl 1+10;
  for i := 0 to 362 do BlockRead(f, Size[i], 2);
  Seek(f, Offs);
  for i := 0 to 362 do begin
    Segm := MemAlloc(Size[i]);
    BlockRead(f, Mem[Segm:0], Size[i]);
    P := Ptr(Segm, 0);
    XBar(0, 400, 4, 16, 1);
    PutSprite(P, 0, 400);
    for a := 0 to 195 do if i = SpriteNums[a] then begin
      Stripe(X, Y, 16, 16, 1);
      PutSprite(P, X, Y);
      X := X+17;
      if (j+1) mod 18 = 0 then begin
        X := 1; Y := Y+17;
      end;
      Inc(j);
    end;
    MoveModeOn;
    asm
       push      ds
       cld
       mov       ax, 4*16
       mul       i
       add       ax, 460*84
       mov       di, ax
       mov       si, 84*400
       mov       ax, 0A000h
       mov       es, ax
       mov       ds, ax
       mov       cx, 16
      @@1:
       push      cx
       mov       cx, 4
       rep       movsb
       add       si, 84-4
       pop       cx
       loop      @@1
       pop       ds
    end;
    MoveModeOff;
    DisposeSprite(P);
    if i and 1 = 0 then VertLine(69+i shr 1, 101, 8, 4);
  end;
  Close(f);
end;

procedure SelectSprite;
var OldSprite,
    X, Y      : Word;
begin
  SetScrPos(0, 200);
  OldSprite := ActiveSprite;
  X := ActiveSprite mod 18; Y := ActiveSprite div 18;
  repeat
    ActiveSprite := Y*18+X;
    Rect(X*17, Y*17+200, 18, 18, 3);
    Ch := UpCase(ReadKey);
    Rect(X*17, Y*17+200, 18, 18, 0);
    case Ch of
      #72 : if Y > 0 then Dec(Y) else begin
              X := 15; Y := 10;
            end;
      #80 : if Y < 10 then begin
              Inc(Y);
              if (Y = 10) and (X > 15) then X := 15;
            end else Y := 0;
      #75 : if X > 0 then Dec(X) else begin
              X := 17; if Y > 0 then Dec(Y) else begin
                X := 15; Y := 10;
              end;
            end;
      #77 : if ((X < 17) and (Y < 10)) or ((X < 15) and (Y = 10)) then Inc(X) else begin
              X := 0; if Y < 10 then Inc(Y) else Y := 0;
            end;
    end
  until Ch in [#27, #13, #32];
  Key[ScSpace] := False; Key[ScReturn] := False;
  if Ch = #27 then ActiveSprite := OldSprite;
  WaitVRetrace;
  SetScrPos(0, 0);
end;

procedure PutBackground(X, Y, Num : Word); assembler;
asm
         push      ds
         cld
         mov       ax, 84
         mul       Y
         add       ax, X
         mov       di, ax
         mov       si, Num
         shl       si, 6
         add       si, 460*84
         mov       ax, 0A000h
         mov       es, ax
         mov       ds, ax
         mov       cx, 16
  @@1:
         push      cx
         mov       cx, 4
         rep       movsb
         add       di, 84-4
         pop       cx
         loop      @@1
         pop       ds
end;

procedure DrawMap;
var i, j : Word;
begin
  MoveModeOn;
  for j := 0 to 10 do
    for i := 0 to 20 do begin
      PutBackground(i shl 2, j shl 4, Level.Map[MapX+i, j]);
      if (Level.Map[MapX+i, j] = 124) and (Level.Setting[MapX+i, j] = Wall) then
        PutBackground(i shl 2, j shl 4, 8);
    end;
  MoveModeOff;
end;

procedure LoadLevel(LevelNum : Byte);
var i, j,
    Typ, Count : Word;
    Setting    : Byte;
    f          : file of LevelType;
begin
  {$I-}
  Assign(f, 'FERRIS.LVL');
  Reset(f);
  Seek(f, LevelNum);
  Read(f, Level);
  Close(f);
  {$I+}
  if IOResult <> 0 then begin
    Assign(f, 'FERRIS.LVL');
    Rewrite(f);
    for i := 0 to 26 do Write(f, Level);
    Close(f);
  end;
  Move(Mem[Palette:Level.BackgroundColor*3], Mem[Palette:3], 3);
  WaitVRetrace;
  SetVGAPal(Palette, 3, 1, 1);
end;

procedure SaveLevel;
var f : file of LevelType;
begin
  Assign(f, 'FERRIS.LVL');
  Reset(f);
  Seek(f, LevelNum);
  Write(f, Level);
  Close(f);
  Saved := True;
  Stripe(92, 76, 133, 15, 0);
  Rect(92, 76, 133, 15, 15);
  Rect(94, 78, 129, 11, 15);
  WriteNText(96, 80, 3, 255, 'Level was saved!');
  Sound(200); Delay(150);
  Sound(800); Delay(150);
  NoSound;
  ReadKey;
end;

procedure AskForSaving;
begin
  Stripe(40, 72, 240, 27, 0);
  Rect(40, 72, 240, 27, 15);
  Rect(42, 74, 236, 23, 15);
  WriteNText(45, 77, 3, 255, 'You haven''t saved this level!');
  WriteNText(45, 87, 3, 255, '      Save it now (Y/N)?');
  Sound(200); Delay(150);
  Sound(800); Delay(150);
  NoSound;
  repeat
    Ch := UpCase(ReadKey);
  until Ch in ['Y', 'N'];
  if Ch = 'Y' then SaveLevel else Saved := True;
end;

procedure ShowLevelNum;
var St : String;
begin
  Str(LevelNum, St);
  WriteNText(50, 179, 3, 0, St+' ');
end;

procedure ShowMapX;
var St : String;
begin
  Str(MapX, St);
  WriteNText(50, 190, 3, 0, St+' ');
end;

procedure ShowActiveSprite;
begin
  MoveModeOn;
  PutBackground(21, 180, SpriteNums[ActiveSprite]);
  MoveModeOff;
end;

procedure ShowSetting;
begin
  Stripe(175, 179, 79, 8, 0);
  WriteNText(175, 179, 3, 255, SettingNames[Level.Setting[CursorX, CursorY]]);
end;

procedure ShowCursor;
begin
  Rect((CursorX-MapX) shl 4, CursorY shl 4, 16, 16, 3);
end;

procedure HideCursor;
begin
  MoveModeOn;
  PutBackground((CursorX-MapX) shl 2, CursorY shl 4, Level.Map[CursorX, CursorY]);
  MoveModeOff;
end;

function GetSetting(Num : Word) : Byte;
begin
  if (Num >= WallStart) and (Num <= WallStart+74) then GetSetting := Wall
    else if (Num >= KillStart) and (Num <= KillStart+48) then GetSetting := Kill
      else if ((Num >= BkgrStart) and (Num <= BkgrStart+60)) or
              (Num >= 230) then GetSetting := Bkgr
        else if (Num >= ClimbStart) and (Num <= ClimbStart+12) then GetSetting := Climb
          else if (Num >= CollectStart) and (Num <= CollectStart+31) then GetSetting := Collect;
end;

procedure PutActiveSprite;
var i, j : Word;
begin
  if (SpriteNums[ActiveSprite] = 247) then
    if CursorX < 10 then begin
      for i := 1 to 10 do
        for j := 0 to 10 do
          if Level.Map[i, j] = 247 then begin
            Level.Map[i, j] := 124;
            MoveModeOn;
            PutBackground((i-MapX) shl 2, j shl 4, 124);
            MoveModeOff;
          end;
    end else begin
      Write(#7);
      Exit;
    end;
  MoveModeOn;
  PutBackground((CursorX-MapX) shl 2, CursorY shl 4, SpriteNums[ActiveSprite]);
  MoveModeOff;
  Level.Map[CursorX, CursorY] := SpriteNums[ActiveSprite];
  Level.Setting[CursorX, CursorY] := GetSetting(SpriteNums[ActiveSprite]);
  Saved := False;
end;

procedure FillLevel;
var i, j : Word;
begin
  Stripe(92, 76, 149, 15, 0);
  Rect(92, 76, 149, 15, 15);
  Rect(94, 78, 145, 11, 15);
  WriteNText(96, 80, 3, 255, 'Really fill (Y/N)?');
  Sound(200); Delay(150);
  Sound(800); Delay(150);
  NoSound;
  repeat
    Ch := UpCase(ReadKey);
  until Ch in ['Y', 'N'];
  if (Ch = 'Y') and (SpriteNums[ActiveSprite] <> 247) then begin
    Saved := False;
    for i := 0 to 199 do
      for j := 0 to 10 do begin
        Level.Map[i, j] := SpriteNums[ActiveSprite];
        Level.Setting[i, j] := GetSetting(SpriteNums[ActiveSprite]);
      end;
  end;
  DrawMap;
end;

procedure ChangeBackgroundColor;
var X, Y, i, j,
    OldColor   : Byte;
    Ch         : Char;
begin
  OldColor := Level.BackgroundColor;
  X := Level.BackgroundColor div 16; Y := Level.BackgroundColor mod 16;
  Stripe(87, 15, 145, 145, 0);
  for j := 0 to 15 do
    for i := 0 to 15 do Stripe(i*9+88, j*9+16, 8, 8, i shl 4+j);
  Stripe(88, 25, 8, 8, 0);
  repeat
    Level.BackgroundColor := X*16+Y;
    Move(Mem[Palette:Level.BackgroundColor*3], Mem[Palette:3], 3);
    WaitVRetrace;
    SetVGAPal(Palette, 3, 1, 1);
    Rect(X*9+87, Y*9+15, 10, 10, 3);
    Ch := UpCase(ReadKey);
    Rect(X*9+87, Y*9+15, 10, 10, 0);
    case Ch of
      #72 : if Y > 0 then Dec(Y) else Y := 15;
      #80 : if Y < 15 then Inc(Y) else Y := 0;
      #75 : if X > 0 then Dec(X) else X := 15;
      #77 : if X < 15 then Inc(X) else X := 0;
    end;
  until Ch in [#27, #32, #13];
  if Ch = #27 then Level.BackgroundColor := OldColor;
  if Level.BackgroundColor <> OldColor then Saved := False;
  Move(Mem[Palette:Level.BackgroundColor*3], Mem[Palette:3], 3);
  WaitVRetrace;
  SetVGAPal(Palette, 3, 1, 1);
  DrawMap;
end;

procedure ChangeSetting(NewSetting : Byte);
begin
  if Level.Map[CursorX, CursorY] <= 229 then Level.Setting[CursorX, CursorY] := NewSetting;
  Saved := False;
end;

procedure Help;
begin
  Stripe(42, 27, 237, 121, 0);
  Rect(42, 26, 237, 122, 15);
  Rect(44, 28, 233, 118, 15);
  WriteNText(45,  30, 3, 255, 'TAB         Select sprite');
  WriteNText(45,  39, 3, 255, 'SPACE/ENTER Set sprite');
  WriteNText(45,  48, 3, 255, '1-5         Change setting');
  WriteNText(45,  57, 3, 255, 'C           Put background');
  WriteNText(45,  66, 3, 255, 'Cursorkeys  Move around');
  WriteNText(45,  75, 3, 255, ',           Fast left');
  WriteNText(45,  84, 3, 255, '.           Fast right');
  WriteNText(45,  93, 3, 255, 'Page up     Next level');
  WriteNText(45, 102, 3, 255, 'Page down   Previous level');
  WriteNText(45, 111, 3, 255, 'ALT+F       Fill level');
  WriteNText(45, 120, 3, 255, 'ALT+P       Change background');
  WriteNText(45, 129, 3, 255, 'ALT+S       Save level');
  WriteNText(45, 138, 3, 255, 'ALT+X       Quit');
  while KeyPressed do ReadKey;
  ReadKey;
  while KeyPressed do ReadKey;
  DrawMap;
end;

procedure Initialize;
var i, j : Word;
begin
  KeyDelay := 0;
  GetIntVec($08, @OldInt8);
  SetIntVec($08, @NewInt8);
  InitNGraph(N320x200, 84);
  LoadPalette('FERRIS_0.PAL', Palette);
  SetVGAPal(Palette, 0, 0, 256);
  TransferBackgrounds;
  XBar(0, 0, 80, 200, 0);
  ActiveSprite := 0;
  CursorX := 0; CursorY := 0;
  MapX := 0;
  for i := 0 to 199 do
    for j := 0 to 11 do Level.Map[i, j] := 124;
  FillChar(Level.Setting, SizeOf(Level.Setting), Bkgr);
  Rect(0, 176, 320, 24, 15);
  Rect(83, 179, 18, 18, 15);
  WriteNText(2, 179, 15, 255, 'Level:');
  WriteNText(2, 190, 15, 255, 'Map-X:');
  WriteNText(110, 179, 15, 0, 'Setting:');
  LevelNum := 0;
  ShowLevelNum;
  ShowMapX;
  ShowActiveSprite;
  ShowSetting;
  WriteNText(110, 190, 15, 0, 'Press ALT+H for help!');
  Quit := False;
  Saved := True;
end;

procedure Done;
begin
  SetIntVec($08, @OldInt8);
  DeAlloc(Palette);
  StandardVideoMode($03);
  TextBackground(Blue); TextColor(Yellow);
  WriteLn('"FERRIS - THE WANDERER" (Level Editor) Copyright (c) 1993 by MEGAHACK');
  WriteLn;
  TextBackground(Black); TextColor(LightGray);
end;

procedure TesterCheck;
var St : String;
begin
  ClrScr;
  WriteLn('As a beta tester you surely know the password, don''t you?');
  Write('Password: ');
  ReadLn(St);
  for i := 1 to Length(St) do St[i] := UpCase(St[i]);
  if St <> 'FOYCOUXDD57569' then begin
    ClrScr;
    Write(#7);
    WriteLn('You are not allowed to acces the game!');
    Halt;
  end else begin
    WriteLn('Password correct!');
    Delay(1000);
  end;
end;

{ --------------------------------[ MAIN ]---------------------------------- }

begin
  if Beta then TesterCheck;
  Initialize;
  LoadLevel(0);
  DrawMap;
  ShowSetting;
  repeat
    OldSetting := Level.Setting[CursorX, CursorY];
    ShowCursor;
    Ch := ReadKey;
    HideCursor;
    case Ch of
      #72 : if CursorY > 0 then Dec(CursorY);
      #80 : if CursorY < 10 then Inc(CursorY);
      #75 : if CursorX > 0 then begin
              Dec(CursorX);
              if (CursorX-MapX = 2) and (MapX > 0) then begin
                Dec(MapX); DrawMap; ShowMapX;
              end;
            end;
      #77 : if CursorX < 199 then begin
              Inc(CursorX);
              if (CursorX-MapX = 17) and (MapX < 180) then begin
                Inc(MapX); DrawMap; ShowMapX;
              end;
            end;
      ',' : begin
              Dec(MapX, 10);
              if MapX < 0 then MapX := 0;
              CursorX := MapX+3;
              DrawMap; ShowMapX;
            end;
      '.' : begin
              Inc(MapX, 10);
              if MapX > 180 then MapX := 180;
              CursorX := MapX+3;
              DrawMap; ShowMapX;
            end;
      #9  : begin
              SelectSprite; ShowActiveSprite;
            end;
      #81 : begin
              if not Saved then AskForSaving;
              if LevelNum > 0 then Dec(LevelNum) else LevelNum := 26;
              LoadLevel(LevelNum);
              DrawMap;
              ShowLevelNum;
            end;
      #73 : begin
              if not Saved then AskForSaving;
              if LevelNum < 26 then Inc(LevelNum) else LevelNum := 0;
              LoadLevel(LevelNum);
              DrawMap;
              ShowLevelNum;
            end;
    end;
    if Key[ScSpace] or Key[ScReturn] then PutActiveSprite;
    if Key[Sc1] then ChangeSetting(0);
    if Key[Sc2] then ChangeSetting(1);
    if Key[Sc3] then ChangeSetting(2);
    if Key[Sc4] then ChangeSetting(3);
    if Key[Sc5] then ChangeSetting(4);
    if Key[ScC] then begin
      OldActiveSprite := ActiveSprite;
      ActiveSprite := 76;
      PutActiveSprite;
      ActiveSprite := OldActiveSprite;
    end;
    if Key[ScAlt] and Key[ScF] then FillLevel;
    if Key[ScAlt] and Key[ScP] then ChangeBackgroundColor;
    if Key[ScAlt] and Key[ScS] then begin
      SaveLevel; DrawMap;
    end;
    if Key[ScAlt] and Key[ScX] then begin
      if not Saved then AskForSaving;
      Quit := True;
    end;
    if Key[ScAlt] and Key[ScH] then Help;
    if Level.Setting[CursorX, CursorY] <> OldSetting then ShowSetting;
  until Quit;
  Done;
end.