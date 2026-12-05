{$M 10000, 0, 10000}
program Intro;

uses Test286, Crt, Sprites, VAS;

var P      : array[0..6] of Pointer;
    Pal    : Word;
    XSinTab,
    YSinTab : array[0..179] of Integer;
    i, j   : Word;
    YPos   : Word;
    X, Y,
    OldX, OldY,
    XIndex, YIndex : array[0..3] of Word;
    XSpeed  : array[0..3] of ShortInt;
    Logo    : Boolean;

procedure ShowPCX(f : String; x, y : Word);
var q : file;
    b : array[0..4096] of Byte;
    anz, pos, c, w, h, e, pack : Word;
begin
  Assign(q, f);
  Reset(q, 1);
  BlockRead(q, b, 128, anz);
  if (b[0] <> 10) or (b[3]  <> 8) then begin
    Close(q);
    Exit;
  end;
  w := Succ((b[9]-b[5])*256+b[8]-b[4]);
  h := Succ((b[11]-b[7])*256+b[10]-b[6]);
  pack := 0;
  c := 0;
  e := y+h;
  repeat
    BlockRead(q, b, 4096, anz);
    pos := 0;
    while (pos < anz) and (y < e) do begin
      if pack <> 0 then begin
        for c := c to c+pack do SetPixel(x+c, y, b[pos]);
        pack :=0;
      end else if (b[pos] and $C0) = $C0 then pack := b[pos] and $3F
                 else begin
                   SetPixel(x+c, y, b[pos]);
                   Inc(c);
                 end;
      Inc(pos);
      if c = w then begin
        c := 0;
        Inc(y);
      end;
    end;
  until (anz = 0) or (y = e);
  Seek(q, FileSize(q)-3*256-1);
  BlockRead(q, b, 3*256+1);
  if b[0] = 12 then begin
    for x := 1 to 3*256+1 do b[x] := b[x] shr 2;
    SetVGAPal(Seg(b[1]), Ofs(b[1]), 0, 256);
  end;
  Close(q);
end;

begin
  Randomize;
  for i := 0 to 179 do begin
    XSinTab[i] := Round(Sin((i*2)/180*Pi)*100);
    YSinTab[i] := Round(Sin((i*2)/180*Pi)*60);
  end;
  for i := 0 to 3 do begin
    X[i] := i*37+2; Y[i] := 65;
    OldX[i] := X[i]; OldY[i] := Y[i];
    YIndex[i] := i*22; XIndex[i] := Random(9)*20;
    XSpeed[i] := 2;
  end;
  InitNGraph(N320x200, 84);
  Set50Hz;
  ShowPCX('C:\APPL\DP2\TEST.PCX', 0, 0);
  XMove(0, 0, 0, 200, 80, 200);
  XMove(0, 0, 0, 400, 80, 200);
  SetSplit(350);
  PelPanSplit;
  SetScrPos(0, 25);
  LoadPalette('JUMPRUN.PAL', Pal);
  SetVGAPal(Pal, 0, 0, 256);
  HorizLine(0, 0, 320, 15);
  YPos := 225;
  for i := 1 to 7 do LoadSprite('INTRO.SPR', i, P[i-1]);
  j := 0;
  Logo := True;
  Inline($FA);
  repeat
    for i := 0 to 3 do begin
      XMove(OldX[i] shr 2, 425+OldY[i], OldX[i] shr 2, YPos+OldY[i], 12, 47);
      OldX[i] := X[i]; OldY[i] := Y[i];
      Inc(XIndex[i]); Inc(YIndex[i]);
      if XIndex[i] = 180 then XIndex[i] := 0;
      if YIndex[i] = 180 then YIndex[i] := 0;
      Inc(X[i], XSpeed[i]);
      if (X[i] <= 2) then begin
        X[i] := 0; XSpeed[i] := 3
      end else if (X[i] >= 270) then begin
        X[i] := 269; XSpeed[i] := -2;
      end;
      Y[i] := 65+YSinTab[YIndex[i]];
    end;
    if Port[$60] = 2 then Logo := not Logo;
    if Logo then begin
      PutSprite(P[0], X[0], YPos+Y[0]);
      PutSprite(P[1], X[1], YPos+Y[1]);
      PutSprite(P[2], X[2], YPos+Y[2]);
      PutSprite(P[3], X[3], YPos+Y[3]);
    end else begin
      PutSprite(P[4], X[0], YPos+Y[0]);
      PutSprite(P[3], X[1], YPos+Y[1]);
      PutSprite(P[5], X[2], YPos+Y[2]);
      PutSprite(P[6], X[3], YPos+Y[3]);
    end;
    SetScrPos(0, YPos);
    if YPos = 25 then YPos := 225 else YPos := 25;
  until Port[$60] = 1;
  Inline($FB);
  for i := 0 to 6 do DisposeSprite(P[i]);
  DeAlloc(Pal);
  StandardVideoMode($03);
end.