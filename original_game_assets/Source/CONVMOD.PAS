program ConvertSTMFiles;

const MaxSongs   = 8;
      PicName    : Array[1..MaxSongs] of String = ('INTRO.MOD',
                                                   'NORMLVL1.MOD',
                                                   'NORMLVL2.MOD',
                                                   'NORMLVL3.MOD',
                                                   'NORMLVL4.MOD',
                                                   'NORMLVL5.MOD',
                                                   'NORMLVL6.MOD',
                                                   'LASTLVL.MOD');
      TargetName = 'FERRIS2.MUS';

var sf, tf     : file;
    P          : Pointer;
    i          : Byte;
    Size       : LongInt;
    Max,
    NumRead,
    NumWritten : Word;

begin
  Max := MaxSongs;
  Assign(tf, TargetName);
  Rewrite(tf, 1);
  BlockWrite(tf, Max, 2);
  for i := 1 to MaxSongs do begin
    Assign(sf, PicName[i]);
    Reset(sf, 1);
    Size := FileSize(sf);
    Close(sf);
    BlockWrite(tf, Size, 4);
  end;
  for i := 1 to MaxSongs do begin
    Assign(sf, PicName[i]);
    Reset(sf, 1);
    GetMem(P, 5000);
    repeat
      BlockRead(sf, P^, 5000, NumRead);
      BlockWrite(tf, P^, NumRead, NumWritten);
    until (NumRead = 0) or (NumWritten <> NumRead);
    Close(sf);
    FreeMem(P, 5000);
  end;
  Close(tf);
end.


                             

