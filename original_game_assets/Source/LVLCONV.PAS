{$M 10000, 0, 10000}
program LevelConvert;

uses Crt, Dos, VAS;

type LevelType = record
       Map             : array[0..200, 0..11] of Word;
       Setting         : array[0..200, 0..11] of Byte;
       BackgroundColor : Byte;
     end;

var f1, f2                       : file of LevelType;
    SourceLevel, DestLevel       : LevelType;
    SourceLevelNum, DestLevelNum : Byte;
    Ch                           : Char;
    St                           : String;

procedure DrawSourceLevel;
var i, j, a : Word;
begin
  Seek(f1, SourceLevelNum);
  Read(f1, SourceLevel);
  for i := 0 to 199 do
    for j := 0 to 11 do
      if SourceLevel.Setting[i, j] = 0 then for a := 0 to 1 do SetPixel(60+i, 10+j shl 1+a, 2)
        else if SourceLevel.Setting[i, j] = 1 then for a := 0 to 1 do SetPixel(60+i, 10+j shl 1+a, 4)
          else if SourceLevel.Setting[i, j] = 2 then for a := 0 to 1 do SetPixel(60+i, 10+j shl 1+a, 0)
            else if SourceLevel.Setting[i, j] = 3 then for a := 0 to 1 do SetPixel(60+i, 10+j shl 1+a, 7)
              else if SourceLevel.Setting[i, j] = 4 then for a := 0 to 1 do SetPixel(60+i, 10+j shl 1+a, 15);
  Stripe(300, 55, 16, 8, 0);
  Str(SourceLevelNum, St);
  WriteNText(300, 55, 15, 255, St);
end;

procedure DrawDestLevel;
var i, j, a : Word;
begin
  Seek(f2, DestLevelNum);
  Read(f2, DestLevel);
  for i := 0 to 199 do
    for j := 0 to 11 do
      if DestLevel.Setting[i, j] = 0 then for a := 0 to 1 do SetPixel(60+i, 80+10+j shl 1+a, 2)
        else if DestLevel.Setting[i, j] = 1 then for a := 0 to 1 do SetPixel(60+i, 80+10+j shl 1+a, 4)
          else if DestLevel.Setting[i, j] = 2 then for a := 0 to 1 do SetPixel(60+i, 80+10+j shl 1+a, 0)
            else if DestLevel.Setting[i, j] = 3 then for a := 0 to 1 do SetPixel(60+i, 80+10+j shl 1+a, 7)
              else if DestLevel.Setting[i, j] = 4 then for a := 0 to 1 do SetPixel(60+i, 80+10+j shl 1+a, 15);
  Stripe(300, 135, 16, 8, 0);
  Str(DestLevelNum, St);
  WriteNText(300, 135, 15, 255, St);
end;

begin
  ClrScr;
  {$I-}
  Assign(f1, 'OLDLEVEL.LVL');
  Reset(f1);
  {$I+}
  if IOResult <> 0 then begin
    WriteLn('Cannot find "OLDLEVEL.LVL"!');
    WriteLn('To run this convert prgram, this file must be in the current');
    WriteLn('directory. This is the file with the levels you want to take');
    WriteLn('over into the game.');
    WriteLn;
    Halt;
  end;
  {$I-}
  Assign(f2, 'FERRIS.LVL');
  Reset(f2);
  {$I+}
  if IOResult <> 0 then begin
    WriteLn('Cannot find "FERRIS.LVL"!');
    WriteLn('To run this convert prgram, this file must be in the current');
    WriteLn('directory. This is the file with the levels of the game.');
    WriteLn;
    Halt;
  end;
  SourceLevelNum := 0; DestLevelNum := 0;
  InitNGraph(N320x200, 80);
  WriteNText(0, 160, 7, 255, 'X and Y : change source level');
  WriteNText(0, 170, 7, 255, ', and . : change destination level');
  WriteNText(0, 180, 7, 255, 'SPACE   : take over source level');
  WriteNText(0, 190, 7, 255, 'RETURN  : exchange levels');
  HorizLine(0, 150, 320, 15);
  HorizLine(0, 152, 320, 15);
  HorizLine(0, 75, 320, 15);
  WriteNText(10, 55, 15, 255, 'OLDLEVEL.LVL');
  WriteNText(10, 135, 15, 255, 'FERRIS.LVL');
  WriteNText(300, 55, 15, 255, '0');
  WriteNText(300, 135, 15, 255, '0');
  WriteNText(250, 55, 15, 255, 'Level:');
  WriteNText(250, 135, 15, 255, 'Level:');
  DrawSourceLevel;
  DrawDestLevel;
  repeat
    Ch := UpCase(ReadKey);
    case Ch of
      'X' : begin
              if SourceLevelNum < 26 then Inc(SourceLevelNum)
                else SourceLevelNum := 0;
              DrawSourceLevel;
            end;
      'Y' : begin
              if SourceLevelNum > 0 then Dec(SourceLevelNum)
                else SourceLevelNum := 26;
              DrawSourceLevel;
            end;
      '.' : begin
              if DestLevelNum < 26 then Inc(DestLevelNum)
                else DestLevelNum := 0;
              DrawDestLevel;
            end;
      ',' : begin
              if DestLevelNum > 0 then Dec(DestLevelNum)
                else DestLevelNum := 26;
              DrawDestLevel;
            end;
      #32 : begin
              Seek(f1, SourceLevelNum);
              Seek(f2, DestLevelNum);
              Read(f1, SourceLevel);
              Write(f2, SourceLevel);
              DrawDestLevel;
              Write(#7);
            end;
      #13 : begin
              Seek(f1, SourceLevelNum);
              Seek(f2, DestLevelNum);
              Read(f1, SourceLevel);
              Read(f2, DestLevel);
              Seek(f1, SourceLevelNum);
              Seek(f2, DestLevelNum);
              Write(f1, DestLevel);
              Write(f2, SourceLevel);
              DrawSourceLevel;
              DrawDestLevel;
              Write(#7);
            end;
    end;
  until Ch = #27;
  StandardVideoMode($03);
  Close(f1);
  Close(f2);
end.