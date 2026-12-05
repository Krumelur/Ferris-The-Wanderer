{$A+,B-,D-,E+,F-,G+,I+,L-,N+,O-,P+,Q-,R-,S-,T-,V-,X+}
{$M 5500, 0, 4096}
program Ferris;

{ Program information:                 }
{ --------------------                 }
{ FERRIS.SPR: 7 concated sprite files: }
{               GAME.SPR      176082   }
{               MOUSE.SPR        379   }
{               PANEL.SPR      21021   }
{               BEE.SPR        20721   }
{               FOOT.SPR       53583   }
{               CARPET.SPR      4776   }
{               ENDSEQ.SPR     19239   }

uses Test386, Crt, Dos, Sprites, Keyb, Misc, NewCrash, MT, VAS, Joystick, AdLib, EMS;

type SetupType = record
       SBInst, AdLibInst : Boolean;
       SBIOAddr, SBIRQ,
       DMACh,
       SampleRate        : Word;
       Use50Hz,
       JoyInst           : Boolean;
     end;

     HiScoreType = array[0..16] of record
       Name  : String[13];
       Level : Byte;
       Score : LongInt;
     end;

     LevelType = record
       Map             : array[0..200, 0..11] of Word;
       Setting         : array[0..200, 0..11] of Byte;
       BackgroundColor : Byte;
     end;

     AnimBkgrType = array[0..100] of record
       X, Y      : Integer;
       StartAnim,
       AnimIndex : ShortInt;
       AnimDir   : ShortInt;
       AnimDelay : Byte;
     end;

     BridgeType = array[1..13] of record
       InUse     : Boolean;
       X, Y      : Integer;
       AnimIndex : Byte;
     end;

     ShotType = array[0..15] of record
       X, Y,
       OldX, OldY,
       StartX     : Integer;
       XSpeed     : ShortInt;
       ShotDelay,
       StartAnim  : Byte;
     end;

     PlayerType = record
       X, Y, OldX, OldY,
       ScrollCheck        : Integer;
       Dir                : Byte;
       StartAnim          : array[0..5] of Byte;
       AnimIndex,
       AnimDelay,
       ActAnim            : Byte;
       Segm               : array[0..47] of Pointer;
       XYIndex            : Byte;
       StartY             : Word;
       Falling,
       Jumping            : Boolean;
       JumpIndex          : Byte;
       JumpSinus          : array[0..179] of Integer;
       JumpStartY         : Word;
       FallDelay          : Byte;
       BoringCounter      : Word;
       Keys               : array[0..2] of Byte;
       Score, LevelScore  : LongInt;
       Lives, LevelLives,
       Time, TimeDelay    : Byte;
       Gun,
       Helicopter,
       Killed,
       Won,
       Invulnerable,
       Shooting           : Boolean;
       InvulnerableCount  : Word;
       ShotX, ShotY,
       ShotOldX, ShotOldY : Integer;
       ShotStartAnim      : Byte;
       ShotXSpeed         : ShortInt;
       ShotYTable         : array[0..179] of Integer;
       ShotIndex          : Byte;
       Cheat              : Boolean;
     end;

     MonsterType = array[0..30] of record
       X, Y,
       OldX, OldY,
       StartX, StartY     : Integer;
       Killed             : Boolean;
       StartAnim          : Word;
       AnimIndex          : Byte;
       AnimDir            : ShortInt;
       XYIndex            : Word;
       Jumping,
       Falling            : Boolean;
       XSpeed, YSpeed     : Integer;
       Shooting           : Boolean;
       ShotX, ShotY,
       ShotOldX, ShotOldY,
       ShotStartX         : Word;
       ShotStartAnim      : Byte;
       ShotXSpeed         : ShortInt;
       CrashNum           : Word;
     end;

     BigMonsterType = record
       X, Y,
       OldX, OldY,
       StartX, StartY,
       ShotX, ShotY,
       OldShotX, OldShotY : Integer;
       XSpeed, YSpeed     : ShortInt;
       AnimIndex,
       XYIndex            : Byte;
       Size               : Byte;
       AnimDir            : ShortInt;
       AnimDelay          : Byte;
       Hits               : Byte;
       NoMoveDelay        : Byte;
       Killed,
       Loaded,
       Visible,
       Shooting           : Boolean;
     end;

const Beta              : Boolean = False;
      MaxAnimBkgrsTypes =  14;
      AnimBkgrStart     =  67;
      NoAnimBkgrInc     = False;
      AnimBkgrInc       = True;
      NoBridgeMelt      = False;
      BridgeMelt        = True;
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
      BigMonsterLevel   : array[0..2] of Byte = (8, 17, 26);
      InternalEffect    : array[0..5, 0..9] of Word = ((3000, 2000, 2500, 1000, 2000, $FFFF, $FFFF, $FFFF, $FFFF, $FFFF),
      { 0=Collect, 1=End of jump, 2=Helicopter }       (400, 300, 200, 100, $FFFF, $FFFF, $FFFF, $FFFF, $FFFF, $FFFF),
      { 3=Shoot  , 4=Jump       , 5=Walk       }       (10, 10, 20, 20, 10, 10, 20, 20, 30, 30),
                                                       (1500, 1400, 1300, 1200, 1100, 1000, 900, 800, 700, 600),
                                                       (100, 200, 300, 400, 500, 600, 700, 800, 900, 1000),
                                                       (40000, $FFFF, $FFFF, 40000, $FFFF, $FFFF, 40000, $FFFF, $FFFF, $FFFF));
      Passwords               : array[1..27] of String[9] = ('QTKLS\',
                                                             'UXSTQ',
                                                             'DK]K[]',
                                                             'XKIR^\aO',
                                                             'LNN\QOT',
                                                             'Z\KK_O^',
                                                             'IU]XYH',
                                                             'TT[W[`N^R',
                                                             'ZK]VR]]b`',
                                                             'IH[T[O',
                                                             'NNN^RX_',
                                                             'OTFZ\LR',
                                                             'IZIRS',
                                                             'QT[TS\',
                                                             'IFYZLN',
                                                             'QTRSS`PZU',
                                                             'TX][_^Z^',
                                                             'WEJ^MH',
                                                             'PXHZT^S__',
                                                             'L\KLWRT',
                                                             'OXRK\RKU',
                                                             'QOO\URMO',
                                                             'JXZMQN]',
                                                             'ONOQI`VX',
                                                             'WKLPN',
                                                             'JXKKT\OP',
                                                             'HNQ\_M');
      GameOffset   = 0;
      MouseOffset  = 0+176082;
      PanelOffset  = 0+176082+379;
      BeeOffset    = 0+176082+379+21021;
      FootOffset   = 0+176082+379+21021+20721;
      CarpetOffset = 0+176082+379+21021+20721+53583;
      EndSeqOffset = 0+176082+379+21021+20721+53583+4776;
      ModNames     : array[0..7] of String[12] = ('FERRIS_0.MUS',
                                                  'FERRIS_1.MUS',
                                                  'FERRIS_2.MUS',
                                                  'FERRIS_3.MUS',
                                                  'FERRIS_4.MUS',
                                                  'FERRIS_5.MUS',
                                                  'FERRIS_6.MUS',
                                                  'FERRIS_7.MUS');

var ToPal, ZeroPal,
    ActPal           : Word;
    Level            : LevelType;
    i, a,
    MapX             : Integer;
    ScrollIndex,
    XPos, YPos,
    ScrollCounter    : Word;
    AnimBkgr         : array[0..MaxAnimBkgrsTypes] of AnimBkgrType;
    MaxAnimBkgrs     : array[0..MaxAnimBkgrsTypes] of Word;
    AnimBkgrDelay    : Byte;
    Bridge           : BridgeType;
    MaxBridges       : Word;
    BridgeMeltDelay,
    BridgeIndex      : Byte;
    CrumbleWall      : AnimBkgrType;
    MaxCrumbleWalls  : Byte;
    Steam            : AnimBkgrType;
    MaxSteams        : Byte;
    Player           : PlayerType;
    Mine             : MonsterType;
    MaxMines         : Byte;
    MineXY           : array[0..179, 0..1] of Integer;
    Bee              : MonsterType;
    MaxBees          : Byte;
    BeeY             : array[0..179] of Integer;
    Mushroom         : MonsterType;
    MaxMushrooms     : Byte;
    Crawler          : MonsterType;
    MaxCrawlers      : Byte;
    Ball             : MonsterType;
    MaxBalls         : Byte;
    Slime            : MonsterType;
    MaxSlimes        : Byte;
    Alien            : MonsterType;
    MaxAliens        : Byte;
    Worm             : MonsterType;
    MaxWorms         : Byte;
    Fish             : MonsterType;
    MaxFishes        : Byte;
    FishY            : array[0..179] of Integer;
    Heli             : MonsterType;
    MaxHelis         : Byte;
    HeliY            : array[0..179] of Integer;
    Sweety           : MonsterType;
    KillY            : array[0..22] of Integer;
    MaxSweeties      : Byte;
    MaxJumpSlimes    : Byte;
    JumpSlime        : MonsterType;
    MaxDrops         : Byte;
    Drop             : MonsterType;
    MonsterSegm      : array[0..79] of Pointer;
    ShotSegm         : array[0..4] of Pointer;
    CrashResult,
    CrashCount       : Word;
    Shot             : ShotType;
    MaxShots         : Byte;
    FontSegm         : array[0..40] of Pointer;
    PanelSegm        : array[0..4] of Pointer;
    MouseSegm        : Pointer;
    LevelNum         : Byte;
    Quit             : Boolean;
    Setup            : SetupType;
    Music,
    SoundFX          : Boolean;
    JoyMinX, JoyMaxX,
    JoyMinY, JoyMaxY,
    JoyDeltaMinX,
    JoyDeltaMaxX,
    JoyDeltaMinY,
    JoyDeltaMaxY     : Word;
    UseJoy           : Boolean;
    FX               : array[0..5, 0..1] of Word;
    BigMonster       : BigMonsterType;
    BigMonsterSegm   : array[0..12] of Pointer;
    OldInt8          : procedure;
    LevelMusic       : Byte;
    SoundCount       : Word;
    SoundIndex       : Byte;
    InternalFX       : Boolean;
    InternalFXNum    : Byte;
    HiScore          : HiScoreType;
    HiScoreFile      : file of HiScoreType;
    St               : String;
    Ch               : Char;
    EMSHandle        : Integer;
    IntroShown       : Boolean;

procedure SetScrPos(X, Y : Word); assembler;
asm
         push      ds
         mov       si, Y
         shl       si, 1
         mov       ax, YTable
         mov       ds, ax
         lodsw
         mov       bx, X
         shr       bx, 2
         add       bx, ax
         mov       al, 0Ch
         mov       dx, 3D4h
         out       dx, al
         inc       dx
         mov       al, bh
         out       dx, al
         dec       dx
         mov       al, 0Dh
         out       dx, al
         inc       dx
         mov       al, bl
         out       dx, al

         mov       dx, 3DAh
  @@0:
         in        al, dx
         test      al, 8
         jne       @@0
  @@1:
         in        al, dx
         test      al, 8
         je        @@1

         in        al, dx
         mov       dx, 3C0h
         mov       al, 13h
         out       dx, al
         mov       ax, X
         and       al, 3
         shl       al, 1
         out       dx, al
         mov       al, 32
         out       dx, al
         pop       ds
end;

procedure MissingFile(Name : String);
begin
  StandardVideoMode($03);
  Write(#7);
  WriteLn('File "', Name, '" is corrupted or missing!!!');
  WriteLn;
  WriteLn('Press any key to reboot...');
  repeat until Port[$60] < $80;
  MemW[$0040:$0072] := $1234;
  if Mem[$F000:$FEEE] = $FC then Inline($B0/$FE/$BA/$64/$00/$EE/$FE);
  Inline($EA/$00/$00/$FF/$FF);
end;

function GetFreeMemory : Word; assembler;
asm
         mov       ah, 48h
         mov       bx, 0FFFFh
         int       21h
         mov       ax, bx
end;

procedure NewInt8; interrupt; assembler;
asm
         mov       ax, 20h
         out       20h, ax
end;

procedure ShowPic(XYPos : Word; Num : Byte);
var i, j, k : Word;
    EMSSeg  : array[0..3] of Word;
    Page    : Byte;
begin
  Num := Num shl 2;
  for i := 0 to 3 do EMSToPageFrame(EMSHandle, Num+i, i);
{  for i := 0 to 3 do EMSSeg[i] := Seg(EMSPageAddr(i)^);
  Port[$3C4] := 2;
  k := 0;
  for j := 0 to 3 do begin
    Port[$3C5] := 1 shl j;
    for i := 0 to 199 do
      for k := 0 to 79 do Mem[$A000:i*84+k] := Mem[EMSSeg[j]:i*80+k];
  end;}
  Page := 0;
  asm
    cli
    cld
    push     ds
    mov      bx, EMSPageFrameSeg
    mov      dx, 3C4h
    mov      al, 2h
    out      dx, al
    inc      dx
    mov      al, 1
    xor      di, di
    mov      cx, 4
  @@0:
    push     cx
    out      dx, al
    push     ax

    xor      si, si
    xor      ax, ax
    mov      al, Page
    shl      ax, 10
    add      ax, bx
    mov      ds, ax

    mov      di, XYPos
    mov      ax, 0A000h
    mov      es, ax
    mov      cx, 200
  @@1:
    push     cx
    mov      cx, 80
    rep      movsb
    pop      cx
    add      di, 4
    loop     @@1

    pop      ax
    pop      cx
    shl      al, 1
    inc      Page
    loop     @@0
    pop      ds
    sti
  end;
end;

procedure PCXToEMS(Name : String; Num : Byte);
var f                     : file;
    Buf                   : Word;
    NumRead, ActPos, Pack : Word;
    ActPage, i            : Word;
    EMSSeg                : array[0..3] of Word;
    Plane                 : Byte;
    PlanePos              : Word;
    Color                 : Byte;
begin
  ActPage := 0;
  Num := Num shl 2;
  for i := 0 to 3 do EMSToPageFrame(EMSHandle, Num+i, i);
  Buf := MemAlloc(64000);
  Assign(f, Name);
  {$I-} Reset(f, 1); {$I+}
  if IOResult <> 0 then MissingFile(Name);
  Seek(f, 128);
  BlockRead(f, Mem[Buf:0], 64000, NumRead);
  Pack := 0;
  Plane := 0;
  PlanePos := 0;
  ActPos := 0;
  for i := 0 to 3 do begin
    EMSSeg[i] := Seg(EMSPageAddr(i)^);
    FillChar(Mem[EMSSeg[i]:$0000], 16000, 0);
  end;
  while (ActPos < NumRead-769) and (PlanePos < 16000) do begin
    if Pack <> 0 then begin
      Color := Mem[Buf:ActPos];
      for i := 0 to Pack-1 do begin
        asm
          mov     di, PlanePos
          xor     ax, ax
          mov     al, Plane
          shl     ax, 10
          add     ax, EMSPageframeSeg
          mov     es, ax
          mov     al, Color
          stosb
          inc     Plane
          mov     al, Plane
          and     al, 3
          jnz     @@0
          mov     Plane, 0
          inc     PlanePos
         @@0:
        end;
      end;
      Pack := 0;
    end else if (Mem[Buf:ActPos] and $C0) = $C0 then Pack := Mem[Buf:ActPos] and $3F
               else begin
                 Color := Mem[Buf:ActPos];
                 asm
                   mov     di, PlanePos
                   xor     ax, ax
                   mov     al, Plane
                   shl     ax, 10
                   add     ax, EMSPageframeSeg
                   mov     es, ax
                   mov     al, Color
                   stosb
                   inc     Plane
                   mov     al, Plane
                   and     al, 3
                   jnz     @@0
                   mov     Plane, 0
                   inc     PlanePos
                  @@0:
                 end;
               end;
    Inc(ActPos);
  end;
  DeAlloc(Buf);
  Close(f);
end;

procedure WriteSt(X, Y : Integer; St : String);
var i : Byte;
begin
  X := X-8;
  for i := 1 to Length(St) do case UpCase(St[i]) of
    'A'..'Z' : PutSprite(FontSegm[Ord(UpCase(St[i]))-65], X+i shl 3, Y);
    '0'..'9' : PutSprite(FontSegm[Ord(St[i])-22], X+i shl 3, Y);
    '.'      : PutSprite(FontSegm[36], X+i shl 3, Y);
    '!'      : PutSprite(FontSegm[37], X+i shl 3, Y);
    '?'      : PutSprite(FontSegm[38], X+i shl 3, Y);
    ''''     : PutSprite(FontSegm[39], X+i shl 3, Y);
    '-'      : PutSprite(FontSegm[40], X+i shl 3, Y);
  end;
end;

procedure PutBackground(X, Y, Num : Integer); assembler;
asm
         push      ds
         cld
         mov       ax, X
         shr       ax, 2
         mov       bx, MapX
         cmp       ax, bx
         jb        @@2
         add       bx, 20
         cmp       ax, bx
         ja        @@2
         cmp       Y, 0
         jnb       @@3
         mov       Y, 0
  @@3:
         mov       si, Y
         shl       si, 1
         mov       ax, YTable
         mov       ds, ax
         lodsw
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
         movsb
         movsb
         movsb
         movsb
         add       di, 84-4
         loop      @@1
  @@2:
         pop       ds
end;

procedure ShowInfos(Num : Byte);
const St : String[6] = '      ';
var i, j,
    Y    :  Word;
    Ch   : Char;
begin
  Inline($FB);
  NoSound;
  Inline($FA);
  if YPos = 25 then Y := 210 else Y := 0;
  MoveModeOff;
  {XMove(XPos shr 2+23, Y+25, XPos shr 2+23, YPos, 36, 100);}
  XMove(XPos shr 2, Y+25, XPos shr 2, YPos, 80, 100);
  for i := 13 to 50 do begin
    WaitVRetrace;
    XMove(XPos shr 2+23, YPos-25+i shl 1-1, XPos shr 2+23, Y+i shl 1-1, 36, 17);
    PutSprite(PanelSegm[Num], XPos+94, Y+i shl 1);
  end;
  Inline($FB);
  i := 0;
  if Num = 4 then begin
    repeat
      if GetKey(ScF) then St[1] := 'F';
      if GetKey(ScE) then St[2] := 'E';
      if GetKey(ScR) then begin
        SetKey(ScR, False);
        if St[3] = 'R' then St[4] := 'R'
          else St[3] := 'R';
      end;
      if GetKey(ScI) then St[5] := 'I';
      if GetKey(ScS) then St[6] := 'S';
    until GetKey(ScP);
    SetKey(ScP, False);
    if St = 'FERRIS' then Player.Cheat := True;
  end else repeat if UseJoy then GetJoystick; until (Port[$60] < $80) or (JoyButton1 and UseJoy);
  MoveModeOn;
  for j := 0 to 10 do
    for i := 0 to 20 do PutBackground((i shl 2)+((XPos shr 4) shl 2), YPos+j shl 4, Level.Map[MapX+i, j]);
  MoveModeOff;
  {XMove(XPos shr 2+23, YPos-25+100, XPos shr 2+23, Y+100, 36, 17);}
  XMove(XPos shr 2, YPos-25+100, XPos shr 2, Y+100, 80, 17);
end;

procedure TransferBackgrounds;
var P        : Pointer;
    Desc     : String[8];
    Count, i : Word;
    Size     : array[0..362] of Word;
    Offs     : LongInt;
    Segm     : Word;
    f        : file;
begin
  WriteNText(15, 80, 15, 255, 'Initializing game...please stand by!');
  Rect(62, 100, 196, 10, 15);
  WriteNText(62, 112, 3, 0, '0%');
  WriteNText(147, 112, 3, 0, '50%');
  WriteNText(230, 112, 3, 0, '100%');
  WriteNText(36, 167, 3, 255, 'Copyright (c) 1993 by MEGAHACK');
  PCXToEMS('FERRIS_0.PIC', 0);
  Stripe(63, 101, 2, 8, 4);
  PCXToEMS('FERRIS_1.PIC', 1);
  Stripe(65, 101, 2, 8, 4);
  PCXToEMS('FERRIS_2.PIC', 2);
  Stripe(67, 101, 2, 8, 4);
  PCXToEMS('FERRIS_3.PIC', 3);
  Stripe(69, 101, 2, 8, 4);
  PCXToEMS('FERRIS_4.PIC', 4);
  Stripe(71, 101, 2, 8, 4);
  PCXToEMS('FERRIS_5.PIC', 5);
  Stripe(73, 101, 2, 8, 4);
  Assign(f, 'FERRIS.FNT');
  {$I-} Reset(f, 1); {$I+}
  if IOResult <> 0 then MissingFile('FERRIS.FNT');
  Mem[Seg(Desc):Ofs(Desc)] := 8;
  BlockRead(f, Mem[Seg(Desc):Ofs(Desc)+1], 8);
  BlockRead(f, Count, 2);
  Offs := Count shl 1+10;
  for i := 0 to 40 do BlockRead(f, Size[i], 2);
  Seek(f, Offs);
  for i := 0 to 40 do begin
    Segm := MemAlloc(Size[i]);
    BlockRead(f, Mem[Segm:0], Size[i]);
    FontSegm[i] := Ptr(Segm, 0);
  end;
  Close(f);
  Assign(f, 'FERRIS.SPR');    { Load PANEL.SPR }
  {$I-} Reset(f, 1); {$I+}
  if IOResult <> 0 then MissingFile('FERRIS.SPR');
  Seek(f, PanelOffset);
  Mem[Seg(Desc):Ofs(Desc)] := 8;
  BlockRead(f, Mem[Seg(Desc):Ofs(Desc)+1], 8);
  BlockRead(f, Count, 2);
  Offs := Count shl 1+10+PanelOffset;
  for i := 0 to 4 do BlockRead(f, Size[i], 2);
  Seek(f, Offs);
  for i := 0 to 4 do begin
    Segm := MemAlloc(Size[i]);
    BlockRead(f, Mem[Segm:0], Size[i]);
    PanelSegm[i] := Ptr(Segm, 0);
  end;
  Close(f);
  LoadSprite('FERRIS.SPR', 1, MouseOffset, MouseSegm);  { Load MOUSE.SPR }
  Assign(f, 'FERRIS.SPR');  { Load GAME.SPR }
  {$I-} Reset(f, 1); {$I+}
  if IOResult <> 0 then MissingFile('FERRIS.SPR');
  Seek(f, GameOffset);
  Mem[Seg(Desc):Ofs(Desc)] := 8;
  BlockRead(f, Mem[Seg(Desc):Ofs(Desc)+1], 8);
  BlockRead(f, Count, 2);
  Offs := Count shl 1+10+GameOffset;
  for i := 0 to 362 do BlockRead(f, Size[i], 2);
  Seek(f, Offs);
  for i := 0 to 362 do begin
    Segm := MemAlloc(Size[i]);
    BlockRead(f, Mem[Segm:0], Size[i]);
    if i < 230 then begin
      P := Ptr(Segm, 0);
      XBar(0, 200, 4, 16, 1);
      PutSprite(P, 0, 200);
      MoveModeOn;
      asm
         push      ds
         cld
         mov       ax, 4*16
         mul       i
         add       ax, 460*84
         mov       di, ax
         mov       si, 84*200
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
    end else if (i >= 230) and (i <= 234) then ShotSegm[i-230] := Ptr(Segm, 0)
          else if (i >= 235) and (i <= 282) then Player.Segm[i-235] := Ptr(Segm, 0)
            else if i >= 283 then MonsterSegm[i-283] := Ptr(Segm, 0)
              else DisposeSprite(P);
    if i and 1 = 0 then VertLine(75+i shr 1, 101, 8, 4);
  end;
  Close(f);
  XBar(0, 0, 80, 200, 0);
end;

procedure DrawRightBorder(Num, ScrollIndex, DestX, DestY : Word); assembler;
asm
         push      ds
         cld
         mov       si, DestY
         shl       si, 1
         mov       ax, YTable
         mov       ds, ax
         lodsw
         add       ax, DestX
         mov       di, ax
         mov       si, Num
         shl       si, 6
         add       si, 460*84
         add       si, ScrollIndex
         mov       ax, 0A000h
         mov       es, ax
         mov       ds, ax
         mov       cx, 16
  @@1:
         movsb
         add       di, 84-1
         inc       si
         inc       si
         inc       si
         loop      @@1
         pop       ds
end;

procedure CopyRightBorder; assembler;
asm
         push      ds
         mov       ax, XPos
         shr       ax, 2
         add       ax, 80
         mov       di, 235*84
         add       di, ax
         mov       si, 25*84
         add       si, ax
         mov       ax, 0A000h
         mov       es, ax
         mov       ds, ax
         mov       cx, 176
  @@1:
         movsb
         add       di, 83
         add       si, 83
         loop      @@1
         pop       ds
end;

procedure LoadLevel(LevelNum : Byte);
var i, j,
    Typ, Count,
    Setting    : Word;
    f          : file of LevelType;
begin
  {$I-}
  Assign(f, 'FERRIS.LVL');
  Reset(f);
  if IOResult <> 0 then MissingFile('FERRIS.LVL');
  Seek(f, LevelNum);
  Read(f, Level);
  Close(f);
  {$I+}
  i := IOResult;
  Move(Mem[ActPal:Level.BackgroundColor*3], Mem[ActPal:3], 3);
  WaitVRetrace;
  CrashCount := 1;
  for i := 0 to 199 do
    for j := 0 to 10 do begin
      Setting := Level.Map[i, j];
      if (Setting >= AnimBkgrStart) and
         (Setting < AnimBkgrStart+MaxAnimBkgrsTypes shl 2) then begin
        Typ := (Setting-AnimBkgrStart) shr 2;
        Inc(MaxAnimBkgrs[Typ]);
        Count := MaxAnimBkgrs[Typ];
        AnimBkgr[Typ, Count].X := i; AnimBkgr[Typ, Count].Y := j;
        AnimBkgr[Typ, Count].StartAnim := Setting;
        if Typ in [0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12] then AnimBkgr[Typ, Count].AnimIndex := Random(4)
          else AnimBkgr[Typ, Count].AnimIndex := 0;
      end;
      if (Setting >= 59) and (Setting <= 62) then begin
        Inc(MaxCrumbleWalls);
        CrumbleWall[MaxCrumbleWalls].X := i shl 2; CrumbleWall[MaxCrumbleWalls].Y := j shl 4;
        CrumbleWall[MaxCrumbleWalls].StartAnim := 59;
        CrumbleWall[MaxCrumbleWalls].AnimIndex := Setting-59;
        CrumbleWall[MaxCrumbleWalls].AnimDir := 1;
      end;
      if Setting = 63 then begin
        Inc(MaxSteams);
        Steam[MaxSteams].X := i shl 2; Steam[MaxSteams].Y := j shl 4;
        Steam[MaxSteams].StartAnim := 63;
        Steam[MaxSteams].AnimIndex := Random(4);
        Steam[MaxSteams].AnimDir := 1;
      end;
      if Setting = 67 then begin
        Inc(MaxShots);
        Shot[MaxShots].X := i shl 4-8; Shot[MaxShots].Y := j shl 4;
        Shot[MaxShots].OldX := Shot[MaxShots].X; Shot[MaxShots].OldY := Shot[MaxShots].Y;
        Shot[MaxShots].StartX := Shot[MaxShots].X;
        Shot[MaxShots].XSpeed := -2;
        Shot[MaxShots].ShotDelay := Random(41);
        Shot[MaxShots].StartAnim := 0;
      end;
      if Setting = 71 then begin
        Inc(MaxShots);
        Shot[MaxShots].X := i shl 4+11; Shot[MaxShots].Y := j shl 4;
        Shot[MaxShots].OldX := Shot[MaxShots].X; Shot[MaxShots].OldY := Shot[MaxShots].Y;
        Shot[MaxShots].StartX := Shot[MaxShots].X;
        Shot[MaxShots].XSpeed := 2;
        Shot[MaxShots].ShotDelay := Random(41);
        Shot[MaxShots].StartAnim := 1;
      end;
      if Setting = 247 then begin
        Player.X := i shl 4; Player.Y := j shl 4;
        Player.OldX := Player.X; Player.OldY := Player.Y;
        Player.ScrollCheck := Player.X-16;
        Level.Map[i, j] := 124;
        SetCrashXYWH(Player.X+3, 10, Player.Y+3, 10, 0);
      end;
      if Setting = 283 then begin
        Inc(MaxBees);
        Bee[MaxBees].X := i shl 4; Bee[MaxBees].Y := j shl 4;
        Bee[MaxBees].OldX := Bee[MaxBees].X; Bee[MaxBees].OldY := Bee[MaxBees].Y;
        Bee[MaxBees].StartX := Bee[MaxBees].X; Bee[MaxBees].StartY := Bee[MaxBees].Y;
        Bee[MaxBees].Killed := False;
        Inc(CrashCount);
        Bee[MaxBees].CrashNum := CrashCount;
        SetCrashXYWH(Bee[MaxBees].X, 16, Bee[MaxBees].Y, 16, Bee[MaxBees].CrashNum);
      end;
      if Setting = 287 then begin
        Inc(MaxMushrooms);
        Mushroom[MaxMushrooms].X := i shl 4; Mushroom[MaxMushrooms].Y := j shl 4;
        Mushroom[MaxMushrooms].OldX := Mushroom[MaxMushrooms].X; Mushroom[MaxMushrooms].OldY := Mushroom[MaxMushrooms].Y;
        Mushroom[MaxMushrooms].StartX := Mushroom[MaxMushrooms].X; Mushroom[MaxMushrooms].StartY := Mushroom[MaxMushrooms].Y;
        Mushroom[MaxMushrooms].Killed := False;
        Inc(CrashCount);
        Mushroom[MaxMushrooms].CrashNum := CrashCount;
        SetCrashXYWH(Mushroom[MaxMushrooms].X, 16, Mushroom[MaxMushrooms].Y, 16, Mushroom[MaxMushrooms].CrashNum);
      end;
      if Setting = 291 then begin
        Inc(MaxWorms);
        Worm[MaxWorms].X := i shl 4; Worm[MaxWorms].Y := j shl 4;
        Worm[MaxWorms].OldX := Worm[MaxWorms].X; Worm[MaxWorms].OldY := Worm[MaxWorms].Y;
        Worm[MaxWorms].StartX := Worm[MaxWorms].X; Worm[MaxWorms].StartY := Worm[MaxWorms].Y;
        Worm[MaxWorms].YSpeed := 0;
        Worm[MaxWorms].Killed := False;
        Inc(CrashCount);
        Worm[MaxWorms].CrashNum := CrashCount;
        SetCrashXYWH(Worm[MaxWorms].X, 16, Worm[MaxWorms].Y, 16, Worm[MaxWorms].CrashNum);
      end;
      if Setting = 295 then begin
        Inc(MaxAliens);
        Alien[MaxAliens].X := i shl 4; Alien[MaxAliens].Y := j shl 4;
        Alien[MaxAliens].OldX := Alien[MaxAliens].X; Alien[MaxAliens].OldY := Alien[MaxAliens].Y;
        Alien[MaxAliens].StartX := Alien[MaxAliens].X; Alien[MaxAliens].StartY := Alien[MaxAliens].Y;
        Alien[MaxAliens].Killed := False;
        Inc(CrashCount);
        Alien[MaxAliens].CrashNum := CrashCount;
        SetCrashXYWH(Alien[MaxAliens].X, 16, Alien[MaxAliens].Y, 16, Alien[MaxAliens].CrashNum);
      end;
      if Setting = 303 then begin
        Inc(MaxSlimes);
        Slime[MaxSlimes].X := i shl 4; Slime[MaxSlimes].Y := j shl 4;
        Slime[MaxSlimes].OldX := Slime[MaxSlimes].X; Slime[MaxSlimes].OldY := Slime[MaxSlimes].Y;
        Slime[MaxSlimes].StartX := Slime[MaxSlimes].X; Slime[MaxSlimes].StartY := Slime[MaxSlimes].Y;
        Slime[MaxSlimes].Killed := False;
        Inc(CrashCount);
        Slime[MaxSlimes].CrashNum := CrashCount;
        SetCrashXYWH(Slime[MaxSlimes].X, 16, Slime[MaxSlimes].Y, 16, Slime[MaxSlimes].CrashNum);
      end;
      if Setting = 307 then begin
        Inc(MaxMines);
        Mine[MaxMines].X := i shl 4; Mine[MaxMines].Y := j shl 4;
        Mine[MaxMines].OldX := Mine[MaxMines].X; Mine[MaxMines].OldY := Mine[MaxMines].Y;
        Mine[MaxMines].StartX := Mine[MaxMines].X; Mine[MaxMines].StartY := Mine[MaxMines].Y;
        Mine[MaxMines].Killed := False;
        Inc(CrashCount);
        Mine[MaxMines].CrashNum := CrashCount;
        SetCrashXYWH(Mine[MaxMines].X, 16, Mine[MaxMines].Y, 16, Mine[MaxMines].CrashNum);
      end;
      if Setting = 311 then begin
        Inc(MaxCrawlers);
        Crawler[MaxCrawlers].X := i shl 4; Crawler[MaxCrawlers].Y := j shl 4;
        Crawler[MaxCrawlers].OldX := Crawler[MaxCrawlers].X; Crawler[MaxCrawlers].OldY := Crawler[MaxCrawlers].Y;
        Crawler[MaxCrawlers].StartX := Crawler[MaxCrawlers].X; Crawler[MaxCrawlers].StartY := Crawler[MaxCrawlers].Y;
        Crawler[MaxCrawlers].Killed := False;
        Inc(CrashCount);
        Crawler[MaxCrawlers].CrashNum := CrashCount;
        SetCrashXYWH(Crawler[MaxCrawlers].X, 16, Crawler[MaxCrawlers].Y, 16, Crawler[MaxCrawlers].CrashNum);
      end;
      if Setting = 315 then begin
        Inc(MaxFishes);
        Fish[MaxFishes].X := i shl 4; Fish[MaxFishes].Y := (j+1) shl 4;
        Fish[MaxFishes].OldX := Fish[MaxFishes].X; Fish[MaxFishes].OldY := Fish[MaxFishes].Y;
        Fish[MaxFishes].StartX := Fish[MaxFishes].X; Fish[MaxFishes].StartY := Fish[MaxFishes].Y;
        Fish[MaxFishes].Killed := False;
        Inc(CrashCount);
        Fish[MaxFishes].CrashNum := CrashCount;
        SetCrashXYWH(Fish[MaxFishes].X, 16, Fish[MaxFishes].Y, 16, Fish[MaxFishes].CrashNum);
      end;
      if Setting = 323 then begin
        Inc(MaxHelis);
        Heli[MaxHelis].X := i shl 4; Heli[MaxHelis].Y := j shl 4;
        Heli[MaxHelis].OldX := Heli[MaxHelis].X; Heli[MaxHelis].OldY := Heli[MaxHelis].Y;
        Heli[MaxHelis].StartX := Heli[MaxHelis].X; Heli[MaxHelis].StartY := Heli[MaxHelis].Y;
        Heli[MaxHelis].Killed := False;
        Inc(CrashCount);
        Heli[MaxHelis].CrashNum := CrashCount;
        SetCrashXYWH(Heli[MaxHelis].X, 16, Heli[MaxHelis].Y, 16, Heli[MaxHelis].CrashNum);
      end;
      if Setting = 327 then begin
        Inc(MaxBalls);
        Ball[MaxBalls].X := i shl 4; Ball[MaxBalls].Y := j shl 4;
        Ball[MaxBalls].OldX := Ball[MaxBalls].X; Ball[MaxBalls].OldY := Ball[MaxBalls].Y;
        Ball[MaxBalls].StartX := Ball[MaxBalls].X; Ball[MaxBalls].StartY := Ball[MaxBalls].Y;
        Ball[MaxBalls].Killed := False;
        Inc(CrashCount);
        Ball[MaxBalls].CrashNum := CrashCount;
        SetCrashXYWH(Ball[MaxBalls].X, 16, Ball[MaxBalls].Y, 16, Ball[MaxBalls].CrashNum);
      end;
      if Setting = 331 then begin
        Inc(MaxSweeties);
        Sweety[MaxSweeties].X := i shl 4; Sweety[MaxSweeties].Y := j shl 4;
        Sweety[MaxSweeties].OldX := Sweety[MaxSweeties].X; Sweety[MaxSweeties].OldY := Sweety[MaxSweeties].Y;
        Sweety[MaxSweeties].StartX := Sweety[MaxSweeties].X; Sweety[MaxSweeties].StartY := Sweety[MaxSweeties].Y;
        Sweety[MaxSweeties].Killed := False;
        Inc(CrashCount);
        Sweety[MaxSweeties].CrashNum := CrashCount;
        SetCrashXYWH(Sweety[MaxSweeties].X, 16, Sweety[MaxSweeties].Y, 16, Sweety[MaxSweeties].CrashNum);
      end;
      if Setting = 343 then begin
        Inc(MaxJumpSlimes);
        JumpSlime[MaxJumpSlimes].X := i shl 4; JumpSlime[MaxJumpSlimes].Y := j shl 4;
        JumpSlime[MaxJumpSlimes].OldX := JumpSlime[MaxJumpSlimes].X;
        JumpSlime[MaxJumpSlimes].OldY := JumpSlime[MaxJumpSlimes].Y;
        JumpSlime[MaxJumpSlimes].StartX := JumpSlime[MaxJumpSlimes].X;
        JumpSlime[MaxJumpSlimes].StartY := JumpSlime[MaxJumpSlimes].Y;
        JumpSlime[MaxJumpSlimes].XSpeed := 1;
        JumpSlime[MaxJumpSlimes].Killed := False;
        Inc(CrashCount);
        JumpSlime[MaxJumpSlimes].CrashNum := CrashCount;
        SetCrashXYWH(JumpSlime[MaxJumpSlimes].X, 16, JumpSlime[MaxJumpSlimes].Y, 16, JumpSlime[MaxJumpSlimes].CrashNum);
      end;
      if Setting = 351 then begin
        Inc(MaxDrops);
        Drop[MaxDrops].X := i shl 4; Drop[MaxDrops].Y := j shl 4;
        Drop[MaxDrops].OldX := Drop[MaxDrops].X; Drop[MaxDrops].OldY := Drop[MaxDrops].Y;
        Drop[MaxDrops].StartX := Drop[MaxDrops].X; Drop[MaxDrops].StartY := Drop[MaxDrops].Y;
        Drop[MaxDrops].Killed := False;
        Inc(CrashCount);
        Drop[MaxDrops].CrashNum := CrashCount;
        SetCrashXYWH(Drop[MaxDrops].X, 16, Drop[MaxDrops].Y, 16, Drop[MaxDrops].CrashNum);
      end;
      if Setting >= 230 then Level.Map[i, j] := 124;
    end;
  for i := 0 to MaxAnimBkgrsTypes do begin
    AnimBkgr[i, 0].X := 0; AnimBkgr[i, 0].Y := 0;
    AnimBkgr[i, 0].StartAnim := 0;
    AnimBkgr[i, 0].AnimIndex := 0;
  end;
  Steam[0].X := 0; Steam[0].Y := 0;
  Steam[0].StartAnim := 63;
  Steam[0].AnimIndex := 0;
  CrumbleWall[0].X := 0; CrumbleWall[0].Y := 0;
  CrumbleWall[0].StartAnim := 59; CrumbleWall[0].AnimIndex := 0;
  CrumbleWall[0].AnimDir := 1;
  Shot[0].OldX := 0; Shot[0].OldY := 176; Shot[i].XSpeed := 0;
  Bee[0].OldX := 0; Bee[0].OldY := 176; Bee[0].Killed := True; Bee[0].CrashNum := 200;
  Mushroom[0].OldX := 0; Mushroom[0].OldY := 176; Mushroom[0].Killed := True; Mushroom[0].CrashNum := 199;
  Worm[0].OldX := 0; Worm[0].OldY := 176; Worm[0].Killed := True; Worm[0].CrashNum := 199;
  Alien[0].OldX := 0; Alien[0].OldY := 176; Alien[0].Killed := True; Alien[0].CrashNum := 199;
  Slime[0].OldX := 0; Slime[0].OldY := 176; Slime[0].Killed := True; Slime[0].CrashNum := 199;
  Mine[0].OldX := -320; Mine[0].OldY := 0; Mine[0].Killed := True; Mine[0].CrashNum := 199;
  Crawler[0].OldX := 0; Crawler[0].OldY := 176; Crawler[0].Killed := True; Crawler[0].CrashNum := 199;
  Fish[0].OldX := 0; Fish[0].OldY := 176; Fish[0].Killed := True; Fish[0].CrashNum := 199;
  Heli[0].OldX := 0; Heli[0].OldY := 176; Heli[0].Killed := True; Heli[i].Shooting := False; Heli[0].CrashNum := 199;
  Ball[0].OldX := 0; Ball[0].OldY := 176; Ball[0].Killed := True; Ball[0].CrashNum := 199;
  Sweety[0].OldX := 0; Sweety[0].OldY := 176; Sweety[0].Killed := True; Sweety[0].CrashNum := 199;
  JumpSlime[0].OldX := 0; JumpSlime[0].OldY := 176; JumpSlime[0].Killed := True; JumpSlime[0].XSpeed := 0;
  JumpSlime[0].CrashNum := 199;
  Drop[0].OldX := 0; Drop[0].OldY := 176; Drop[0].Killed := True; Drop[0].CrashNum := 199;
  InitCrash(MaxBees+MaxMushrooms+MaxWorms+MaxAliens+MaxSlimes+MaxMines+
            MaxCrawlers+MaxFishes+MaxBalls+MaxHelis+MaxSweeties+MaxJumpSlimes+
            MaxDrops+2);
  SetupCrashAlive(1, 0);
end;

procedure AnimBackgrounds(AnimInc : Boolean);
var X, Y, Typ, Count : Word;
begin
  for Typ := 0 to MaxAnimBkgrsTypes do
    for Count := 0 to MaxAnimBkgrs[Typ] do begin
      X := AnimBkgr[Typ, Count].X; Y := AnimBkgr[Typ, Count].Y;
      if AnimInc then begin
        if AnimBkgr[Typ, Count].AnimIndex < 3 then Inc(AnimBkgr[Typ, Count].AnimIndex)
          else AnimBkgr[Typ, Count].AnimIndex := 0;
        Level.Map[X, Y] := AnimBkgr[Typ, Count].StartAnim+AnimBkgr[Typ, Count].AnimIndex
      end;
      PutBackground(X shl 2, Y shl 4+YPos,
      AnimBkgr[Typ, Count].StartAnim+AnimBkgr[Typ, Count].AnimIndex);
  end;
end;

procedure CrumbleWalls(AnimInc : Boolean);
var i    : Byte;
    X, Y : Word;
begin
  for i := 0 to MaxCrumbleWalls do begin
    X := CrumbleWall[i].X shr 2; Y := CrumbleWall[i].Y shr 4;
    Inc(CrumbleWall[i].AnimDelay);
    if AnimInc then begin
      if ((CrumbleWall[i].AnimDelay >= 110) and ((CrumbleWall[i].AnimIndex > 0) and
                                                 (CrumbleWall[i].AnimIndex < 4))) or
         ((CrumbleWall[i].AnimDelay >= 250) and ((CrumbleWall[i].AnimIndex = 0) or
                                                 (CrumbleWall[i].AnimIndex = 4))) then begin
        CrumbleWall[i].AnimDelay := 0;
        Inc(CrumbleWall[i].AnimIndex, CrumbleWall[i].AnimDir);
        Level.Map[X, Y] := CrumbleWall[i].StartAnim+CrumbleWall[i].AnimIndex;
        Level.Setting[X, Y] := Wall;
        if CrumbleWall[i].AnimIndex = 4 then begin
          CrumbleWall[i].AnimDir := -1;
          Level.Map[X, Y] := 124;
          Level.Setting[X, Y] := Bkgr;
        end else if CrumbleWall[i].AnimIndex = 0 then CrumbleWall[i].AnimDir := 1;
      end;
    end;
    PutBackground(CrumbleWall[i].X, YPos+CrumbleWall[i].Y, Level.Map[X, Y]);
  end;
end;

procedure SteamOut(AnimInc : Boolean);
var i    : Byte;
    X, Y : Word;
begin
  for i := 0 to MaxSteams do begin
    X := Steam[i].X shr 2; Y := Steam[i].Y shr 4;
    Inc(Steam[i].AnimDelay);
    if AnimInc then begin
      if ((Steam[i].AnimDelay >= 20) and ((Steam[i].AnimIndex >= -1) and
                                          (Steam[i].AnimIndex < 4))) or
         ((Steam[i].AnimDelay >= 250) and (Steam[i].AnimIndex = 4)) then begin
        Steam[i].AnimDelay := 0;
        Inc(Steam[i].AnimIndex, Steam[i].AnimDir);
        Level.Map[X, Y] := Steam[i].StartAnim+Steam[i].AnimIndex;
        Level.Setting[X, Y] := Kill;
        if Steam[i].AnimIndex >= 4 then begin
          if Steam[i].AnimIndex = 5 then Steam[i].AnimIndex := -1;
          Steam[i].AnimDir := 1;
          Level.Map[X, Y] := 124;
          Level.Setting[X, Y] := Bkgr;
        end;
      end;
    end;
    PutBackground(Steam[i].X, YPos+Steam[i].Y, Level.Map[X, Y]);
  end;
end;

procedure CheckBridge;
var X, Y,
    ModX, ModY,
    Setting, i, j : Word;
begin
  X := Player.X shr 4; Y := Player.Y shr 4;
  ModX := Player.X and 15; ModY := Player.Y and 15;
  if (ModX = 0) and (Level.Map[X, Y+1] = 55) then begin
    Inc(BridgeIndex);
    if BridgeIndex = 13 then BridgeIndex := 1;
    Bridge[BridgeIndex].X := X; Bridge[BridgeIndex].Y := Y+1;
    Bridge[BridgeIndex].InUse := True;
    Bridge[BridgeIndex].AnimIndex := 0;
    Level.Map[X, Y+1] := 56;
  end else if (ModX <> 0) and ((Level.Map[X, Y+1] = 55) or
                               (Level.Map[X+1, Y+1] = 55)) then begin
             if Level.Map[X, Y+1] = 55 then begin
               Inc(BridgeIndex);
               if BridgeIndex = 13 then BridgeIndex := 1;
               Bridge[BridgeIndex].X := X; Bridge[BridgeIndex].Y := Y+1;
               Bridge[BridgeIndex].InUse := True;
               Bridge[BridgeIndex].AnimIndex := 0;
               Level.Map[X, Y+1] := 56;
             end;
             if Level.Map[X+1, Y+1] = 55 then begin
               Inc(BridgeIndex);
               if BridgeIndex = 13 then BridgeIndex := 1;
               Bridge[BridgeIndex].X := X+1; Bridge[BridgeIndex].Y := Y+1;
               Bridge[BridgeIndex].InUse := True;
               Bridge[BridgeIndex].AnimIndex := 0;
               Level.Map[X+1, Y+1] := 56
             end;
           end;
end;

procedure MeltBridges(Melt : Boolean);
var X, Y : Word;
    i    : Byte;
begin
  for i := 1 to 13 do
    if Bridge[i].InUse then begin
      X := Bridge[i].X; Y := Bridge[i].Y;
      if Melt then
        if Bridge[i].AnimIndex < 3 then begin
          Inc(Bridge[i].AnimIndex);
          Level.Map[X, Y] := 55+Bridge[i].AnimIndex;
        end else begin
          if Level.Map[X, Y] = 124 then Bridge[i].InUse := False;
          Level.Map[X, Y] := 124;
          Level.Setting[X, Y] := Bkgr;
        end;
      PutBackground(X shl 2, Y shl 4+YPos, Level.Map[X, Y]);
    end;
end;

procedure RestoreBackground2x2(X, Y : Word);
var a, b, a2, b2,
    X2, Y2       : Word;
begin
  asm
     mov           ax, X           { a := X shr 4; b := (Y-YPos) shr 4; }
     shr           ax, 4           { a2 := a+1; b2 := b+1;              }
     mov           a, ax           { X := a shl 2; Y := b shl 4+YPos;   }
     mov           bx, ax          { X2 := X+4; Y2 := Y+16;             }
     shl           bx, 2
     mov           X, bx
     add           bx, 4
     mov           X2, bx
     inc           ax
     mov           a2, ax
     mov           ax, Y
     sub           ax, YPos
     shr           ax, 4
     mov           b, ax
     mov           bx, ax
     shl           bx, 4
     add           bx, YPos
     mov           Y, bx
     add           bx, 16
     mov           Y2, bx
     inc           ax
     mov           b2, ax
  end;
  PutBackground(X , Y , Level.Map[a , b ]);
  PutBackground(X2, Y , Level.Map[a2, b ]);
  PutBackground(X , Y2, Level.Map[a , b2]);
  PutBackground(X2, Y2, Level.Map[a2, b2]);
end;

procedure RestoreBackground2x1(X, Y : Word);
var a, b, a2, b2,
    X2, Y2       : Word;
begin
  asm
     mov           ax, X           { a := X shr 4; b := (Y-YPos) shr 4; }
     shr           ax, 4           { a2 := a+1;                         }
     mov           a, ax           { X := a shl 2; Y := b shl 4+YPos;   }
     mov           bx, ax          { X2 := X+4;                         }
     shl           bx, 2
     mov           X, bx
     add           bx, 4
     mov           X2, bx
     inc           ax
     mov           a2, ax
     mov           ax, Y
     sub           ax, YPos
     shr           ax, 4
     mov           b, ax
     mov           bx, ax
     shl           bx, 4
     add           bx, YPos
     mov           Y, bx
  end;
  PutBackground(X , Y , Level.Map[a , b ]);
  PutBackground(X2, Y , Level.Map[a2, b ]);
end;

procedure RestoreBackground1x2(X, Y : Word);
var a, b, a2, b2,
    X2, Y2       : Word;
begin
  asm
     mov           ax, X           { a := X shr 4; b := (Y-YPos) shr 4; }
     shr           ax, 4           { b2 := b+1;                         }
     mov           a, ax           { X := a shl 2; Y := b shl 4+YPos;   }
     shl           ax, 2
     mov           X, ax
     mov           ax, Y
     sub           ax, YPos
     shr           ax, 4
     mov           b, ax
     mov           bx, ax
     shl           bx, 4
     add           bx, YPos
     mov           Y, bx
     add           bx, 16
     mov           Y2, bx
     inc           ax
     mov           b2, ax
  end;
  PutBackground(X, Y , Level.Map[a, b ]);
  PutBackground(X, Y2, Level.Map[a, b2]);
end;

procedure IncPlayerAnimIndex; assembler;
asm
         mov       al, Player.Jumping    { if (not Player.Jumping) and (not Player.Falling) then Inc(Player.AnimDelay);     }
         and       al, al                { if Player.AnimDelay = 8 then begin                                               }
         jnz       @@1                   {   Player.AnimDelay := 0;                                                         }
         mov       al, Player.Falling    {   if Player.AnimIndex < 3 then Inc(Player.AnimIndex) else Player.AnimIndex := 0; }
         and       al, al                { end;                                                                             }
         jnz       @@1
         inc       Player.AnimDelay
         cmp       Player.AnimDelay, 8
         jne       @@1
         mov       al, Setup.AdLibInst
         and       al, al
         jz        @@2
         mov       al, Player.Helicopter
         and       al, al
         jnz       @@2
         mov       ax, Player.Boringcounter
         and       ax, ax
         jnz       @@2
         mov       al, SoundFX
         and       al, al
         jz        @@2
         push      6
         call      ToneOff
         push      6
         push      147
         push      17
         call      ToneOn
  @@2:
         mov       Player.AnimDelay, 0
         inc       Player.AnimIndex
         cmp       Player.AnimIndex, 4
         jne       @@1
         mov       Player.AnimIndex, 0
  @@1:
end;

procedure RestoreBeeMonster;
var i, j : Byte;
    X, Y : Word;
begin
  X := (BigMonster.OldX shr 4) shl 2; Y := (BigMonster.OldY shr 4) shl 4;
  for i := 0 to 4 do
    for j := 0 to 4 do begin
      PutBackground(X+i shl 2, Y+j shl 4+YPos,
                    Level.Map[X shr 2+i, Y shr 4+j]);
    end;
end;

procedure RestoreFootMonster;
var i, j, a, b : Byte;
    X, Y       : Word;
begin
  X := ((BigMonster.OldX shr 4) shl 2); Y := (BigMonster.OldY shr 4) shl 4;
  i := X shr 2; j := Y shr 4;
  for a := 0 to 2 do
    for b := 0 to 8 do PutBackground(X+4*4+a shl 2, Y+b shl 4+YPos, Level.Map[i+4+a, j+b]);
  for a := 0 to 3 do
    for b := 0 to 2 do PutBackground(X+a shl 2, Y+6*16+b shl 4+YPos, Level.Map[i+a, j+6+b]);
  for a := 0 to 2 do PutBackground(X+4+a shl 2, Y+5*16+YPos, Level.Map[i+1+a, j+5]);
  for a := 0 to 2 do begin
    PutBackground(X+4*4+a shl 2, YPos, Level.Map[i+4+a, 0]);
    PutBackground(X+4*4+a shl 2, 1*16+YPos, Level.Map[i+4+a, 1]);
  end;
  if BigMonster.Killed then
    for a := 0 to 5 do
      for b := 0 to 5 do PutBackground(X+a shl 2, Y+b shl 4+80+YPos, Level.Map[i+a, j+5+b]);
end;

procedure RestoreCarpet;
var i, j         : Byte;
    X, Y,
    ShotX, ShotY : Word;
begin
  X := (BigMonster.OldX shr 4) shl 2; Y := (BigMonster.OldY shr 4) shl 4;
  ShotX := (BigMonster.OldShotX shr 4) shl 2; ShotY := (BigMonster.OldShotY shr 4) shl 4;
  for i := 0 to 6 do
    for j := 0 to 2 do
      PutBackground(X+i shl 2, Y+YPos+j shl 4, Level.Map[X shr 2+i, Y shr 4+j]);
  PutBackground(X+8, Y+YPos-32, Level.Map[X shr 2+2, Y shr 4-2]);
  PutBackground(X+12, Y+YPos-32, Level.Map[X shr 2+3, Y shr 4-2]);
  PutBackground(X+8, Y+YPos-16, Level.Map[X shr 2+2, Y shr 4-1]);
  PutBackground(X+12, Y+YPos-16, Level.Map[X shr 2+3, Y shr 4-1]);
  PutBackground(ShotX, ShotY+YPos, Level.Map[ShotX shr 2, ShotY shr 4]);
  PutBackground(ShotX+4, ShotY+YPos, Level.Map[ShotX shr 2+1, ShotY shr 4]);
  PutBackground(ShotX, ShotY+YPos+16, Level.Map[ShotX shr 2, ShotY shr 4+1]);
  PutBackground(ShotX+4, ShotY+YPos+16, Level.Map[ShotX shr 2+1, ShotY shr 4+1]);
end;

procedure Scroll;
var i, j, a : Word;
begin
  if (LevelNum = BigMonsterLevel[1]) and (BigMonster.Y = 32) and
     BigMonster.Visible then SetScrPos(XPos, YPos+BigMonster.AnimDir)
    else SetScrPos(XPos, YPos);
  asm
     mov           ax, YPos     { if YPos = 235 then YPos := 25 else YPos := 235;}
     cmp           YPos, 235
     jne           @@1
     mov           YPos, 25
     jmp           @@2
    @@1:
     mov           YPos, 235
    @@2:
     call          MoveModeOn
     push          Player.OldX   { RestoreBackground2x2(Player.OldX, YPos+Player.OldY); }
     mov           ax, YPos
     add           ax, Player.OldY
     push          ax
     call          RestoreBackground2x2
  end;
  for i := 0 to MaxMines do
    RestoreBackground2x2(Mine[i].OldX, YPos+Mine[i].OldY);
  for i := 0 to MaxBees do
    RestoreBackground2x2(Bee[i].OldX, YPos+Bee[i].OldY);
  for i := 0 to MaxMushrooms do
    RestoreBackground1x2(Mushroom[i].OldX, YPos+Mushroom[i].OldY);
  for i := 0 to MaxCrawlers do
    RestoreBackground2x2(Crawler[i].OldX, YPos+Crawler[i].OldY);
  for i := 0 to MaxBalls do
    RestoreBackground1x2(Ball[i].OldX, YPos+Ball[i].OldY);
  for i := 0 to MaxSlimes do
    RestoreBackground2x2(Slime[i].OldX, YPos+Slime[i].OldY);
  for i := 0 to MaxAliens do
    RestoreBackground2x2(Alien[i].OldX, YPos+Alien[i].OldY);
  for i := 0 to MaxWorms do
    RestoreBackground2x2(Worm[i].OldX, YPos+Worm[i].OldY);
  for i := 0 to MaxFishes do
    RestoreBackground1x2(Fish[i].OldX, YPos+Fish[i].OldY);
  for i := 0 to MaxHelis do begin
    RestoreBackground2x2(Heli[i].OldX, YPos+Heli[i].OldY);
    RestoreBackground2x2(Heli[i].ShotOldX, YPos+Heli[i].ShotOldY);
  end;
  for i := 0 to MaxSweeties do
    RestoreBackground2x2(Sweety[i].OldX, YPos+Sweety[i].OldY);
  for i := 0 to MaxJumpSlimes do
    RestoreBackground2x1(JumpSlime[i].OldX, YPos+JumpSlime[i].OldY);
  for i := 0 to MaxDrops do
    RestoreBackground1x2(Drop[i].OldX, YPos+Drop[i].OldY);
  for i := 0 to MaxShots do
    RestoreBackground2x1(Shot[i].OldX, YPos+Shot[i].OldY);
  if LevelNum = BigMonsterLevel[0] then RestoreBeeMonster
    else if LevelNum = BigMonsterLevel[1] then RestoreFootMonster
      else if LevelNum = BigMonsterLevel[2] then RestoreCarpet;
  asm
     push          Player.ShotOldX              { RestoreBackground2x2(Player.ShotOldX, YPos+Player.ShotOldY); }
     mov           ax, YPos
     add           ax, Player.ShotOldY
     push          ax
     call          RestoreBackground2x2
     mov           ax, Player.InvulnerableCount { if Player.InvulnerableCount > 0 then RestoreBackground2x2(XPos, YPos); }
     and           ax, ax
     jz            @@1
     push          XPos
     push          YPos
     call          RestoreBackground2x1
    @@1:
     cmp           AnimBkgrDelay, 12   { if AnimBkgrDelay = 12 then begin }
     jne           @@2                 {   AnimBkgrDelay := 0;            }
     mov           AnimBkgrDelay, 0    {   AnimBackgrounds(NoAnimBkgrInc);}
     push          NoAnimBkgrInc       { end;                             }
     call          AnimBackgrounds
    @@2:
     push          NoAnimBkgrInc       { CrumbleWalls(NoAnimBkgrInc);     }
     call          CrumbleWalls
     push          NoAnimBkgrInc       { SteamOut(NoAnimBkgrInc);         }
     call          SteamOut
     cmp           ScrollCounter, 4
     jb            @@3
     mov           ScrollCounter, 0    { ScrollCounter := 0;           }
     inc           ScrollIndex         { Inc(ScrollIndex);             }
     cmp           ScrollIndex, 4      { if ScrollIndex = 4 then begin }
     jne           @@3                 { Inc(MapX); ScrollIndex := 0;  }
     inc           MapX
     mov           ScrollIndex, 0
    @@3:
  end;
  j := MapX+20;
  a := XPos shr 2+80;
  for i := 0 to 10 do DrawRightBorder(Level.Map[j, i], ScrollIndex, a, 25+i shl 4);
  CopyRightBorder;
end;

procedure ShowLives;
begin
  Str(Player.Lives, St);
  if Player.Lives < 10 then St := '0'+St;
  XBar(39, 9, 4, 8, 0);
  WriteSt(156, 9, St);
end;

procedure ShowScore;
var i, Len : Byte;
begin
  MoveModeOff;
  Str(Player.Score, St);
  Len := Length(St);
  if Len <= 5 then for i := 0 to 5-Len do St := '0'+St;
  XBar(13, 9, 12, 8, 0);
  WriteSt(52, 9, St);
  MoveModeOn;
end;

procedure ShowLevelNum;
begin
  Str(LevelNum, St);
  MoveModeOff;
  if LevelNum < 10 then St := '0'+St;
  Stripe(227, 9, 16, 8, 0);
  WriteSt(227, 9, St);
  MoveModeOn;
end;

procedure ShowTime;
begin
  Str(Player.Time, St);
  if Player.Time < 10 then St := '0'+St;
  XBar(73, 9, 4, 8, 0);
  WriteSt(292, 9, St);
end;

procedure ShowInvulnerableCount;
begin
  Str(Player.InvulnerableCount, St);
  if Player.InvulnerableCount < 10 then St := '0'+St;
  WriteSt(XPos+2, YPos+2, St);
end;

function MayGo(Dir : Word) : Boolean;
var X, Y,
    ModX, ModY,
    UpY,
    Setting    : Word;
begin
  MayGo := False;
  X := Player.X shr 4; Y := Player.Y shr 4;
  ModX := Player.X and 15; ModY := Player.Y and 15;
  UpY := (Player.Y+15) shr 4;
  case Dir of
    1 : begin
          if (not Player.Helicopter) then begin
            if ModX <= 2 then begin
              if ((Level.Setting[X, UpY] = Climb) or
                  (Level.Setting[X, Y] = Climb)) and
                 (Level.Setting[X, UpY-1] <> Wall) and (Player.Y > 0) then begin
                MayGo := True;
                Dec(Player.X, ModX);
                Exit;
              end;
            end else if ModX >= 14 then begin
              if ((Level.Setting[X+1, UpY] = Climb) or
                  (Level.Setting[X+1, Y] = Climb)) and
                 (Level.Setting[X+1, UpY-1] <> Wall) and (Player.Y > 0) then begin
                MayGo := True;
                Inc(Player.X, 16-ModX);
                Exit;
              end;
            end;
          end;
          MayGo := ((((ModX <> 0) and (((Level.Setting[X, UpY] = Climb) and
                                        (Level.Setting[X+1, UpY] = Climb)) or
                                       ((Level.Setting[X, Y] = Climb) and
                                        (Level.Setting[X+1, Y] = Climb))) and
                                       (Level.Setting[X, UpY-1] <> Wall) and
                                       (Level.Setting[X+1, UpY-1] <> Wall))) or
                   ((Player.Helicopter and
                     ((ModX = 0) and (Level.Setting[X, UpY-1] <> Wall))) or
                    (Player.Helicopter and
                     ((ModX <> 0) and ((Level.Setting[X, UpY-1] <> Wall) and
                                       (Level.Setting[X+1, UpY-1] <> Wall))))) and
                    (Player.Y > 0));
        end;
    2 : begin
          if (not Player.Helicopter) then begin
            if ModX <= 2 then begin
              if ((Level.Setting[X, Y+1] = Climb) or
                  (Level.Setting[X, Y] = Climb)) and
                 (Level.Setting[X, Y+1] <> Wall) then begin
                MayGo := True;
                Dec(Player.X, ModX);
                Exit;
              end;
            end else if ModX >= 14 then begin
              if ((Level.Setting[X+1, Y+1] = Climb) or
                  (Level.Setting[X+1, Y] = Climb)) and
                 (Level.Setting[X+1, Y+1] <> Wall) then begin
                MayGo := True;
                Inc(Player.X, 16-ModX);
                Exit;
              end;
            end;
          end;
          MayGo := (((ModX <> 0) and (((Level.Setting[X, Y+1] = Climb) and
                                       (Level.Setting[X+1, Y+1] = Climb)) or
                                      ((Level.Setting[X, Y] = Climb) and
                                       (Level.Setting[X+1, Y] = Climb))) and
                                      (Level.Setting[X, Y+1] <> Wall) and
                                      (Level.Setting[X+1, Y+1] <> Wall))) or
                   ((Player.Helicopter and
                    ((ModX = 0) and (Level.Setting[X, Y+1] <> Wall))) or
                    (Player.Helicopter and
                    ((ModX <> 0) and ((Level.Setting[X, Y+1] <> Wall) and
                                      (Level.Setting[X+1, Y+1] <> Wall)))));
        end;
    3 : begin
          Dec(X); { X := X-1 wird von hier... }
          Setting := Level.Map[X, Y];
          if (ModX = 0) and (ModY = 0) and (Setting >= 52) and
                                           (Setting <= 54) and
                                           (Player.Keys[Setting-52] > 0) then begin
            Dec(Player.Keys[Setting-52]);
            Level.Map[X, Y] := 124;
            Level.Setting[X, Y] := Bkgr;
          end;
          Inc(X); { bis hier gebraucht }
          Setting := Level.Setting[X-1, Y];
          MayGo := (((ModX = 0) and
                     (((ModY = 0) and (Setting <> Wall)) or
                      ((ModY <> 0) and ((Setting <> Wall) and
                                        (Level.Setting[X-1, Y+1] <> Wall))))) or

                    ((ModX <> 0) and
                     (((ModY = 0) and (Level.Setting[X, Y] <> Wall)) or
                      ((ModY <> 0) and ((Level.Setting[X, Y] <> Wall) and
                                        (Level.Setting[X, Y+1] <> Wall)))))) and
                   (Player.ScrollCheck > 0);
        end;
    4 : begin
          Inc(X); { X := X+1 wird ständig benötigt }
          Setting := Level.Map[X, Y];
          if (ModX = 0) and (ModY = 0) and (Setting >= 52) and
                                           (Setting <= 54) and
                                           (Player.Keys[Setting-52] > 0) then begin
            Dec(Player.Keys[Setting-52]);
            Level.Map[X, Y] := 124;
            Level.Setting[X, Y] := Bkgr;
          end;
          Setting := Level.Setting[X, Y];
          MayGo := (((ModY = 0) and (Setting <> Wall)) or
                    ((ModY <> 0) and ((Setting <> Wall) and
                                      (Level.Setting[X, Y+1] <> Wall)))) and
                   (Player.X < 10*320-16);
        end;
  end;
end;

function FallDown : Boolean;
var X, Y, DownY : Word;
    ModX        : Byte;
    Setting     : Word;
begin
  X := Player.X shr 4; Y := Player.Y shr 4;
  ModX := Player.X and 15;
  DownY := Y+1;
  FallDown := False;
  Setting := Level.Setting[X, DownY];
  if ((((ModX = 0) and ((Setting <> Wall) and
                        (Setting <> Climb) and
                        (Level.Setting[X, Y] <> Climb))) or
      (ModX <> 0) and ((Setting <> Wall) and
                       (Setting <> Climb) and
                       (Level.Setting[X+1, DownY] <> Wall) and
                       (Level.Setting[X+1, DownY] <> Climb) and
                       (Level.Setting[X, Y] <> Climb) and
                       (Level.Setting[X+1, Y] <> Climb))) and
     (not Player.Jumping)) or (Player.Y < 0) then begin
    FallDown := True;
    Player.Falling := True;
  end else if Player.Falling then begin
    if SoundFX and (not Setup.AdLibInst) then begin
      InternalFX := True; InternalFXNum := 1;
      SoundCount := 0; SoundIndex := 0;
    end else if SoundFX then begin ToneOff(2); ToneOn(2, 174, 7); end;
    Player.Falling := False;
    Player.BoringCounter := 180;
    CheckBridge;
  end;
end;

function MayJump : Boolean;
var X, Y       : Integer;
    ModX, ModY : Byte;
begin
  X := Player.X shr 4; Y := Player.Y shr 4-1;
  ModX := Player.X and 15; ModY := Player.Y and 15;
  MayJump := (((ModX = 0) and (Level.Setting[X, Y] <> Wall)) or
              ((ModX <> 0) and ((Level.Setting[X, Y] <> Wall) and
                                (Level.Setting[X+1, Y] <> Wall)))) and
             (not Player.Falling) and (Player.Y > 0);
  if (ModX = 0) and
     ((Level.Map[X, Y] = 50) or (Level.Map[X, Y] = 51)) then begin
    if SoundFX and (not Setup.AdLibInst) then begin
      InternalFX := True; InternalFXNum := 0;
      SoundCount := 0; SoundIndex := 0;
    end else if SoundFX then begin
      ToneOff(0); ToneOn(0, 174, 10);
    end;
    Level.Map[X, Y] := Level.Map[X, Y]-23;
    PutBackground(X shl 2, 25+Y shl 4, Level.Map[X, Y]);
    PutBackground(X shl 2, 235+Y shl 4, Level.Map[X, Y]);
    Player.Score := Player.Score+200;
    ShowScore;
  end else if (ModX <> 0) and
              (((Level.Map[X, Y] = 50) or (Level.Map[X, Y] = 51)) or
               ((Level.Map[X+1, Y] = 50) or (Level.Map[X+1, Y] = 51))) then begin
    if (Level.Map[X, Y] = 50) or (Level.Map[X, Y] = 51) then begin
      if SoundFX and (not Setup.AdLibInst) then begin
        InternalFX := True; InternalFXNum := 0;
        SoundCount := 0; SoundIndex := 0;
      end else if SoundFX then begin
        ToneOff(0); ToneOn(0, 174, 10);
      end;
      Level.Map[X, Y] := Level.Map[X, Y]-23;
      PutBackground(X shl 2, 25+Y shl 4, Level.Map[X, Y]);
      PutBackground(X shl 2, 235+Y shl 4, Level.Map[X, Y]);
      Player.Score := Player.Score+200;
      ShowScore;
    end;
    if (Level.Map[X+1, Y] = 50) or (Level.Map[X+1, Y] = 51) then begin
      if SoundFX and (not Setup.AdLibInst) then begin
        InternalFX := True; InternalFXNum := 0;
        SoundCount := 0; SoundIndex := 0;
      end else if SoundFX then begin
        ToneOff(0); ToneOn(0, 174, 10);
      end;
      Level.Map[X+1, Y] := Level.Map[X+1, Y]-23;
      PutBackground((X+1) shl 2, 25+Y shl 4, Level.Map[X+1, Y]);
      PutBackground((X+1) shl 2, 235+Y shl 4, Level.Map[X+1, Y]);
      Player.Score := Player.Score+200;
      ShowScore;
    end;
  end;
end;

procedure CheckCollect;
var X, Y,
    Setting    : Word;
begin
  X := (Player.X+8) shr 4; Y := (Player.Y+8) shr 4;
  Setting := Level.Setting[X, Y];
  if (Setting = Kill) and (not Player.Killed) then begin
    if SoundFX then begin
      ToneOff(5); ToneOn(5, 35, 12);
    end;
    Player.Killed := True;
    Player.StartY := Player.Y;
    Player.XYIndex := 0;
  end;
  if Setting = Collect then begin
    if SoundFX and (not Setup.AdLibInst) then begin
      InternalFX := True; InternalFXNum := 0;
      SoundCount := 0; SoundIndex := 0;
    end else if SoundFX then begin
      ToneOff(0); ToneOn(0, 174, 10);
    end;
    Setting := Level.Map[X, Y];
    if (Setting >= 222) and (Setting <= 224) then begin
      Inc(Player.Keys[Setting-222]);
    end else if Setting = 220 then begin
          if Player.Lives < 99 then Inc(Player.Lives);
          MoveModeOff;
          ShowLives;
          MoveModeOn;
        end else if Setting = 221 then Player.Gun := True
          else if Setting = 225 then begin
            if SoundFX and (not Setup.AdLibInst) then begin
              InternalFX := True; InternalFXNum := 2;
              SoundCount := 0; SoundIndex := 0;
            end else if SoundFX then begin
              ToneOff(4); ToneOn(4, 100, 8);
            end;
            Player.Helicopter := True;
            Player.ActAnim := 20;
            Player.Falling := False;
          end else if Setting = 226 then begin
                Player.Invulnerable := True;
                Player.InvulnerableCount := 20;
              end else if Setting = 227 then begin
                Player.Time := Player.Time+20;
                if Player.Time > 99 then Player.Time := 99;
              end else if Setting >= 228 then Player.Won := True
                else if Setting = 124 then begin
                      Level.Map[X, Y] := 27;
                      Level.Setting[X, Y] := Wall;
                      Player.Score := Player.Score+150;
                      ShowScore;
                      Exit;
                    end;
    Level.Setting[X, Y] := Bkgr;
    Level.Map[X, Y] := 124;
    Player.Score := Player.Score+150;
    ShowScore;
  end;
end;

procedure MovePlayerShot;
var i : Byte;
begin
  if Player.Shooting then begin
    Player.ShotOldX := Player.ShotX; Player.ShotOldY := Player.ShotY;
      Inc(Player.ShotX, Player.ShotXSpeed);
      if not Player.Helicopter then Player.ShotY := Player.Y+Player.ShotYTable[Player.ShotIndex];
      if Player.ShotIndex < 179 then Inc(Player.ShotIndex)
        else Player.ShotIndex := 0;
      if ((Player.ShotXSpeed < 0) and (Player.ShotX < XPos-12)) or
         ((Player.ShotXSpeed > 0) and (Player.ShotX > XPos+323)) then begin
        Player.Shooting := False;
        Player.ShotIndex := 0;
        SetupCrashAlive(1, 0);
      end;
      if (Player.ShotX >= XPos-2) and (Player.ShotX <= XPos+320) then
        PutSprite(ShotSegm[Player.ShotStartAnim], Player.ShotX, YPos+Player.ShotY);
      if Player.Helicopter then SetCrashXYWH(Player.ShotX, 16, Player.ShotY+3, 6, 1)
        else SetCrashXYWH(Player.ShotX, 8, Player.ShotY, 8, 1)
    end;
end;

procedure MoveMines;
var i    : Byte;
    X, a : Integer;
begin
  for i := 0 to MaxMines do
    if not Mine[i].Killed then begin
      Mine[i].OldX := Mine[i].X; Mine[i].OldY := Mine[i].Y;
      if Mine[i].XYIndex < 179 then Inc(Mine[i].XYIndex)
        else Mine[i].XYIndex := 0;
      Mine[i].X := Mine[i].StartX+MineXY[Mine[i].XYIndex, 0];
      Mine[i].Y := Mine[i].StartY+MineXY[Mine[i].XYIndex, 1];
      if Mine[i].Y < 0 then Mine[i].Y := 0;
      if Mine[i].XYIndex and 7 = 0 then
        if Mine[i].AnimIndex < 3 then Inc(Mine[i].AnimIndex)
          else Mine[i].AnimIndex := 0;
      if (Mine[i].X >= XPos-12) and (Mine[i].X <= XPos+320) then
        PutSprite(MonsterSegm[Mine[i].StartAnim+Mine[i].AnimIndex], Mine[i].X, YPos+Mine[i].Y);
      SetCrashXYWH(Mine[i].X+1, 14, Mine[i].Y, 14, Mine[i].CrashNum);
    end;
end;

procedure MoveBees;
var i : Byte;
begin
  for i := 0 to MaxBees do begin
    Bee[i].OldX := Bee[i].X; Bee[i].OldY := Bee[i].Y;
    if not Bee[i].Killed then begin
      if Bee[i].XYIndex < 179 then Inc(Bee[i].XYIndex)
        else Bee[i].XYIndex := 0;
      if (Bee[i].X shr 4) <= (MapX+25) then Dec(Bee[i].X);
      if Bee[i].X <= XPos-14 then Bee[i].Killed := True;
      Bee[i].Y := Bee[i].StartY+BeeY[Bee[i].XYIndex];
      if Bee[i].Y < 0 then Bee[i].Y := 0;
      if Bee[i].XYIndex and 7 = 0 then
        if Bee[i].AnimIndex < 3 then Inc(Bee[i].AnimIndex)
          else Bee[i].AnimIndex := 0;
      SetCrashXYWH(Bee[i].X+1, 14, Bee[i].Y+2, 12, Bee[i].CrashNum);
    end else if Bee[i].Y < 176 then begin
               if Bee[i].XYIndex < 22 then begin
                 Inc(Bee[i].XYIndex);
                 Bee[i].Y := Bee[i].StartY+KillY[Bee[i].XYIndex];
                 if Bee[i].Y < 0 then Bee[i].Y := 0;
               end else Inc(Bee[i].Y, 4);
             end;
    if (Bee[i].X >= XPos-12) and (Bee[i].X <= XPos+320) and (Bee[i].Y < 176) then
      PutSprite(MonsterSegm[Bee[i].StartAnim+Bee[i].AnimIndex], Bee[i].X, YPos+Bee[i].Y);
  end;
end;

procedure MoveMushrooms;
var i : Byte;
begin
  for i := 0 to MaxMushrooms do begin
    Mushroom[i].OldX := Mushroom[i].X; Mushroom[i].OldY := Mushroom[i].Y;
    if not Mushroom[i].Killed then begin
      if (AnimBkgrDelay and 7 = 0) and (not Mushroom[i].Jumping) and (not Mushroom[i].Falling) then
        if Mushroom[i].AnimIndex < 3 then Inc(Mushroom[i].AnimIndex)
          else Mushroom[i].Jumping := True;
      if Mushroom[i].Jumping then begin
        if (MushRoom[i].AnimIndex > 0) and (AnimBkgrDelay and 7 = 0) then Dec(Mushroom[i].AnimIndex);
        if Mushroom[i].Y > Mushroom[i].StartY-32 then Dec(Mushroom[i].Y)
          else begin
            Mushroom[i].Jumping := False;
            Mushroom[i].Falling := True;
          end;
      end;
      if Mushroom[i].Falling then
        if Mushroom[i].Y < Mushroom[i].StartY then Inc(Mushroom[i].Y)
          else Mushroom[i].Falling := False;
      SetCrashXYWH(Mushroom[i].X+1, 14, Mushroom[i].Y+2, 14, Mushroom[i].CrashNum);
    end else if Mushroom[i].Y < 176 then begin
               if Mushroom[i].XYIndex < 22 then begin
                 Inc(Mushroom[i].XYIndex);
                 Mushroom[i].Y := Mushroom[i].StartY+KillY[Mushroom[i].XYIndex];
                 if Mushroom[i].Y < 0 then Mushroom[i].Y := 0;
               end else Inc(Mushroom[i].Y, 4);
             end;
    if (Mushroom[i].X >= XPos-12) and (Mushroom[i].X <= XPos+320) and (Mushroom[i].Y < 176) then
      PutSprite(MonsterSegm[Mushroom[i].StartAnim+Mushroom[i].AnimIndex], Mushroom[i].X, YPos+Mushroom[i].Y);
  end;
end;

procedure MoveCrawlers;
var i : Byte;
begin
  for i := 0 to MaxCrawlers do begin
    Crawler[i].OldX := Crawler[i].X; Crawler[i].OldY := Crawler[i].Y;
    if not Crawler[i].Killed then begin
      if AnimBkgrDelay and 7 = 0 then
        if Crawler[i].AnimIndex < 3 then Inc(Crawler[i].AnimIndex)
          else Crawler[i].AnimIndex := 0;
      Inc(Crawler[i].X, Crawler[i].XSpeed);
      if (Crawler[i].XSpeed = -1) and (Level.Setting[Crawler[i].X shr 4, Crawler[i].Y shr 4+1] <> Wall) then
        Crawler[i].XSpeed := 1;
      if (Crawler[i].XSpeed = 1) and (Level.Setting[(Crawler[i].X+15) shr 4, Crawler[i].Y shr 4+1] <> Wall) then
        Crawler[i].XSpeed := -1;
      SetCrashXYWH(Crawler[i].X+1, 14, Crawler[i].Y+5, 11, Crawler[i].CrashNum);
    end else if Crawler[i].Y < 176 then begin
               if Crawler[i].XYIndex < 22 then begin
                 Inc(Crawler[i].XYIndex);
                 Crawler[i].Y := Crawler[i].StartY+KillY[Crawler[i].XYIndex];
                 if Crawler[i].Y < 0 then Crawler[i].Y := 0;
               end else Inc(Crawler[i].Y, 4);
             end;
    if (Crawler[i].X >= XPos-12) and (Crawler[i].X <= XPos+320) and (Crawler[i].Y < 176) then
      PutSprite(MonsterSegm[Crawler[i].StartAnim+Crawler[i].AnimIndex], Crawler[i].X, YPos+Crawler[i].Y);
  end;
end;

procedure MoveBalls;
var i : Byte;
begin
  for i := 0 to MaxBalls do
    if not Ball[i].Killed then begin
      Ball[i].OldX := Ball[i].X; Ball[i].OldY := Ball[i].Y;
      if (AnimBkgrDelay and 3 = 0) and (not Ball[i].Jumping) and (not Ball[i].Falling) then
        if Ball[i].AnimIndex < 3 then Inc(Ball[i].AnimIndex)
          else begin
            Ball[i].Jumping := True;
            Ball[i].AnimIndex := 0;
          end;
      if Ball[i].Jumping then begin
        if Ball[i].Y > Ball[i].StartY-32 then Dec(Ball[i].Y)
          else begin
            Ball[i].Jumping := False;
            Ball[i].Falling := True;
          end;
      end;
      if Ball[i].Falling then
        if Ball[i].Y < Ball[i].StartY then Inc(Ball[i].Y)
          else Ball[i].Falling := False;
      if (Ball[i].X >= XPos-12) and (Ball[i].X <= XPos+320) then
        PutSprite(MonsterSegm[Ball[i].StartAnim+Ball[i].AnimIndex], Ball[i].X, YPos+Ball[i].Y);
      SetCrashXYWH(Ball[i].X+2, 10, Ball[i].Y+5, 11, Ball[i].CrashNum);
    end;
end;

procedure MoveSlimes;
var i : Byte;
begin
  for i := 0 to MaxSlimes do begin
    Slime[i].OldX := Slime[i].X; Slime[i].OldY := Slime[i].Y;
    if not Slime[i].Killed then begin
      if AnimBkgrDelay and 7 = 0 then
        if Slime[i].AnimIndex < 3 then Inc(Slime[i].AnimIndex)
          else Slime[i].AnimIndex := 0;
      if (Player.Y > Slime[i].Y) and
         (((Slime[i].X+10 >= Player.X) and (Slime[i].X <= Player.X)) or
          ((Slime[i].X <= Player.X+10) and (Slime[i].X+15 >= Player.X+10))) then Slime[i].Falling := True;
      if Slime[i].Falling then begin
        Slime[i].XSpeed := 0;
        Slime[i].YSpeed := 1;
      end;
      Inc(Slime[i].X, Slime[i].XSpeed);
      Inc(Slime[i].Y, Slime[i].YSpeed);
      if Slime[i].Y >= 176 then Slime[i].Killed := True;
      if (Level.Setting[Slime[i].X shr 4, Slime[i].Y shr 4-1] <> Wall) or
         (Level.Setting[(Slime[i].X+15) shr 4, Slime[i].Y shr 4-1] <> Wall) then
        Slime[i].XSpeed := -Slime[i].XSpeed;
      SetCrashXYWH(Slime[i].X+2, 12, Slime[i].Y, 14, Slime[i].CrashNum);
    end else if Slime[i].Y < 176 then begin
               if Slime[i].XYIndex < 22 then begin
                 Inc(Slime[i].XYIndex);
                 Slime[i].Y := Slime[i].StartY+KillY[Slime[i].XYIndex];
                 if Slime[i].Y < 0 then Slime[i].Y := 0;
               end else Inc(Slime[i].Y, 4);
             end;
    if (Slime[i].X >= XPos-12) and (Slime[i].X <= XPos+320) and (Slime[i].Y < 176) then
      PutSprite(MonsterSegm[Slime[i].StartAnim+Slime[i].AnimIndex], Slime[i].X, YPos+Slime[i].Y);
  end;
end;

procedure MoveAliens;
var i : Byte;
begin
  for i := 0 to MaxAliens do begin
    Alien[i].OldX := Alien[i].X; Alien[i].OldY := Alien[i].Y;
    if not Alien[i].Killed then begin
      if AnimBkgrDelay and 7 = 0 then
        if Alien[i].AnimIndex < 3 then Inc(Alien[i].AnimIndex)
          else Alien[i].AnimIndex := 0;
      if Alien[i].XSpeed = -2 then Alien[i].XSpeed := -1
        else if Alien[i].XSpeed = 2 then Alien[i].XSpeed := 1;
      if (Alien[i].XSpeed < 0) and (Alien[i].X <= Player.X+80) and
         (Player.X < Alien[i].X) then Alien[i].XSpeed := -2
        else if (Alien[i].XSpeed > 0) and (Alien[i].X >= Player.X-64) and
                (Player.X > Alien[i].X) then Alien[i].XSpeed := 2;
      Inc(Alien[i].X, Alien[i].XSpeed);
      if (Alien[i].XSpeed < 0) and (Level.Setting[Alien[i].X shr 4, Alien[i].Y shr 4+1] <> Wall) then begin
        Alien[i].XSpeed := 1;
        Alien[i].StartAnim := 16;
      end;
      if (Alien[i].XSpeed > 0) and (Level.Setting[(Alien[i].X+15) shr 4, Alien[i].Y shr 4+1] <> Wall) then begin
        Alien[i].XSpeed := -1;
        Alien[i].StartAnim := 12;
      end;
      SetCrashXYWH(Alien[i].X+2, 12, Alien[i].Y+1, 14, Alien[i].CrashNum);
    end else if Alien[i].Y < 176 then begin
               if Alien[i].XYIndex < 22 then begin
                 Inc(Alien[i].XYIndex);
                 Alien[i].Y := Alien[i].StartY+KillY[Alien[i].XYIndex];
                 if Alien[i].Y < 0 then Alien[i].Y := 0;
               end else Inc(Alien[i].Y, 4);
             end;
    if (Alien[i].X >= XPos-12) and (Alien[i].X <= XPos+320) and (Alien[i].Y < 176) then
      PutSprite(MonsterSegm[Alien[i].StartAnim+Alien[i].AnimIndex], Alien[i].X, YPos+Alien[i].Y);
  end;
end;

procedure MoveWorms;
var i : Byte;
begin
  for i := 0 to MaxWorms do begin
    Worm[i].OldX := Worm[i].X; Worm[i].OldY := Worm[i].Y;
    if not Worm[i].Killed then begin
      if (Worm[i].X and 15 = 0) and
         (Worm[i].Y and 15 = 0) and (Level.Setting[Worm[i].X shr 4, Worm[i].Y shr 4+1] <> Wall) then
        Worm[i].YSpeed := 1;
      if ((Worm[i].X shr 4) <= (MapX+25)) and
         (Worm[i].YSpeed = 0) and (YPos = 25) then Dec(Worm[i].X);
      Inc(Worm[i].Y, Worm[i].YSpeed);
      if Worm[i].Y and 15 = 0 then Worm[i].YSpeed := 0;
      if (Worm[i].Y >= 176) or (Worm[i].X <= XPos-12) then Worm[i].Killed := True;
      if AnimBkgrDelay and 7 = 0 then
        if Worm[i].AnimIndex < 3 then Inc(Worm[i].AnimIndex)
          else Worm[i].AnimIndex := 0;
      SetCrashXYWH(Worm[i].X+1, 14, Worm[i].Y+10, 6, Worm[i].CrashNum);
    end else if Worm[i].Y < 176 then begin
               if Worm[i].XYIndex < 22 then begin
                 Inc(Worm[i].XYIndex);
                 Worm[i].Y := Worm[i].StartY+KillY[Worm[i].XYIndex];
                 if Worm[i].Y < 0 then Worm[i].Y := 0;
               end else Inc(Worm[i].Y, 4);
             end;
    if (Worm[i].X >= XPos-12) and (Worm[i].X <= XPos+320) and (Worm[i].Y < 176) then
      PutSprite(MonsterSegm[Worm[i].StartAnim+Worm[i].AnimIndex], Worm[i].X, YPos+Worm[i].Y);
  end;
end;

procedure MoveFishes;
var i    : Byte;
    X, Y : Word;
begin
  for i := 0 to MaxFishes do
    if not Fish[i].Killed then begin
      Fish[i].OldX := Fish[i].X; Fish[i].OldY := Fish[i].Y;
      if AnimBkgrDelay and 7 = 0 then
        if Fish[i].AnimIndex < 3 then Inc(Fish[i].AnimIndex)
          else Fish[i].AnimIndex := 0;
      if Fish[i].XYIndex < 179 then Inc(Fish[i].XYIndex)
        else Fish[i].XYIndex := 0;
      Fish[i].Y := Fish[i].StartY+FishY[Fish[i].XYIndex];
      if Fish[i].Y > Fish[i].OldY then Fish[i].StartAnim := 36
        else if Fish[i].Y < Fish[i].OldY then Fish[i].StartAnim := 32;
      if Fish[i].X < XPos-12 then Fish[i].Killed := True;
      if (Fish[i].X >= XPos-12) and (Fish[i].X <= XPos+320) then
        PutSprite(MonsterSegm[Fish[i].StartAnim+Fish[i].AnimIndex], Fish[i].X, YPos+Fish[i].Y);
      SetCrashXYWH(Fish[i].X+2, 12, Fish[i].Y+2, 12, Fish[i].CrashNum);
    end;
  MoveModeOn;
  for i := 0 to MaxFishes do begin
    X := Fish[i].StartX shr 2; Y := Fish[i].StartY;
    PutBackground(X, Y+YPos, Level.Map[X shr 2, Y shr 4]);
  end;
  MoveModeOff;
end;

procedure MoveHelis;
var i : Byte;
begin
  for i := 0 to MaxHelis do begin
    Heli[i].OldX := Heli[i].X; Heli[i].OldY := Heli[i].Y;
    if not Heli[i].Killed then begin
      Heli[i].ShotOldX := Heli[i].ShotX;
      if Heli[i].XYIndex < 179 then Inc(Heli[i].XYIndex)
        else Heli[i].XYIndex := 0;
      if (Heli[i].X shr 4) <= (MapX+25) then Dec(Heli[i].X);
      if Heli[i].X <= XPos-16 then Heli[i].Killed := True;
      Heli[i].Y := Heli[i].StartY+HeliY[Heli[i].XYIndex];
      if Heli[i].Shooting then begin
        if TestCrash(0, Heli[i].ShotX, 16, Heli[i].ShotY+6, 10) and (not Player.Invulnerable) then begin
          if SoundFX then begin
            ToneOff(5); ToneOn(5, 35, 12);
          end;
          Player.Killed := True;
          Player.StartY := Player.Y;
          Player.XYIndex := 0;
        end;
        if (Heli[i].ShotX shr 4) <= (MapX+24) then Inc(Heli[i].ShotX, Heli[i].ShotXSpeed);
        if Heli[i].ShotX <= XPos-16 then Heli[i].Shooting := False;
      end;
      if (Heli[i].Y >= Player.Y+5) and (Heli[i].Y <= Player.Y+10) and
         (not Heli[i].Shooting) then begin
        Heli[i].Shooting := True;
        Heli[i].ShotX := Heli[i].X-12; Heli[i].ShotY := Heli[i].Y;
        Heli[i].ShotOldX := Heli[i].ShotX; Heli[i].ShotOldY := Heli[i].ShotY;
        Heli[i].StartX := Heli[i].ShotX;
        Heli[i].ShotStartAnim := 2;
        Heli[i].ShotXSpeed := -2;
      end;
      if Heli[i].Y < 0 then Heli[i].Y := 0;
      if Heli[i].XYIndex and 7 = 0 then
        if Heli[i].AnimIndex < 3 then Inc(Heli[i].AnimIndex)
          else Heli[i].AnimIndex := 0;
      if Heli[i].Shooting and (Heli[i].ShotX >= XPos-12) and (Heli[i].ShotX <= XPos+320) then
        PutSprite(ShotSegm[Heli[i].ShotStartAnim], Heli[i].ShotX, YPos+Heli[i].ShotY);
      SetCrashXYWH(Heli[i].X+3, 10, Heli[i].Y+4, 8, Heli[i].CrashNum);
    end else if Heli[i].Y < 176 then begin
               if Heli[i].XYIndex < 22 then begin
                 Inc(Heli[i].XYIndex);
                 Heli[i].Y := Heli[i].StartY+KillY[Heli[i].XYIndex];
                 if Heli[i].Y < 0 then Heli[i].Y := 0;
               end else Inc(Heli[i].Y, 4);
             end;
    if (Heli[i].X >= XPos-12) and (Heli[i].X <= XPos+320) and (Heli[i].Y < 176) then
      PutSprite(MonsterSegm[Heli[i].StartAnim+Heli[i].AnimIndex], Heli[i].X, YPos+Heli[i].Y);
  end;
end;

procedure MoveSweeties;
var i : Byte;
begin
  for i := 0 to MaxSweeties do begin
    Sweety[i].OldX := Sweety[i].X; Sweety[i].OldY := Sweety[i].Y;
    if not Sweety[i].Killed then begin
      if AnimBkgrDelay and 7 = 0 then
        if Sweety[i].AnimIndex < 3 then Inc(Sweety[i].AnimIndex)
          else Sweety[i].AnimIndex := 0;
      if (Sweety[i].X and 15 = 0) and
         (Sweety[i].Y and 15 = 0) and (Level.Setting[Sweety[i].X shr 4, Sweety[i].Y shr 4+1] <> Wall) and
                                      (Level.Setting[Sweety[i].X shr 4, Sweety[i].Y shr 4+1] <> Climb) then begin
        Sweety[i].YSpeed := 1; Sweety[i].XSpeed := 0;
      end;
      Inc(Sweety[i].Y, Sweety[i].YSpeed);
      Inc(Sweety[i].X, Sweety[i].XSpeed);
      if Sweety[i].Y >= 176 then Sweety[i].Killed := True;
      if (Sweety[i].YSpeed = 1) and (Sweety[i].Y and 15 = 0) then begin
        Sweety[i].XSpeed := 1; Sweety[i].YSpeed := 0;
        Sweety[i].StartAnim := 48;
      end;
      if (Sweety[i].XSpeed < 0) and (Sweety[i].X and 15 = 0) and
         (Level.Setting[Sweety[i].X shr 4-1, Sweety[i].Y shr 4] = Wall) then begin
        Sweety[i].XSpeed := 1;
        Sweety[i].StartAnim := 52;
      end;
      if (Sweety[i].XSpeed > 0) and (Level.Setting[Sweety[i].X shr 4+1, Sweety[i].Y shr 4] = Wall) then begin
        Sweety[i].XSpeed := -1;
        Sweety[i].StartAnim := 48;
      end;
      SetCrashXYWH(Sweety[i].X+3, 10, Sweety[i].Y+2, 12, Sweety[i].CrashNum);
    end else if Sweety[i].Y < 176 then begin
               if Sweety[i].XYIndex < 22 then begin
                 Inc(Sweety[i].XYIndex);
                 Sweety[i].Y := Sweety[i].StartY+KillY[Sweety[i].XYIndex];
                 if Sweety[i].Y < 0 then Sweety[i].Y := 0;
               end else Inc(Sweety[i].Y, 4);
             end;
    if (Sweety[i].X >= XPos-12) and (Sweety[i].X <= XPos+320) and (Sweety[i].Y < 176) then
      PutSprite(MonsterSegm[Sweety[i].StartAnim+Sweety[i].AnimIndex], Sweety[i].X, YPos+Sweety[i].Y);
  end;
end;

procedure MoveJumpSlimes;
var i    : Byte;
    X, Y : Word;
begin
  if MaxJumpSlimes > 0 then
    for i := 1 to MaxJumpSlimes do begin
      JumpSlime[i].OldX := JumpSlime[i].X; JumpSlime[i].OldY := JumpSlime[i].Y;
      if JumpSlime[i].X and 15 = 0 then begin
        X := JumpSlime[i].X shr 4; Y := JumpSlime[i].Y shr 4;
        if (JumpSlime[i].XSpeed <> 0) and
           (Level.Setting[X+JumpSlime[i].XSpeed, Y] = Wall) then begin
          JumpSlime[i].XSpeed := 0;
          JumpSlime[i].AnimIndex := 0;
          JumpSlime[i].AnimDir := 1;
          if Level.Setting[X+1, Y] = Wall then JumpSlime[i].StartAnim := 64
            else JumpSlime[i].StartAnim := 56;
        end;
      end;
      if AnimBkgrDelay and 7 = 0 then begin
        if JumpSlime[i].XSpeed <> 0 then begin
          Inc(JumpSlime[i].AnimIndex);
          if JumpSlime[i].AnimIndex = 4 then JumpSlime[i].AnimIndex := 0;
        end else if JumpSlime[i].XSpeed = 0 then begin
          Inc(JumpSlime[i].AnimIndex, JumpSlime[i].AnimDir);
          if (JumpSlime[i].AnimIndex = 3) or
             (JumpSlime[i].AnimIndex = 0) then JumpSlime[i].AnimDir := -JumpSlime[i].AnimDir;
          if JumpSlime[i].AnimIndex = 0 then begin
            JumpSlime[i].StartAnim := 60;
            if Level.Setting[X+1, Y] = Wall then JumpSlime[i].XSpeed := -1
              else JumpSlime[i].XSpeed := 1;
          end;
        end;
      end;
      Inc(JumpSlime[i].X, JumpSlime[i].XSpeed);
      SetCrashXYWH(JumpSlime[i].X+3, 10, JumpSlime[i].Y+2, 12, JumpSlime[i].CrashNum);
      if (JumpSlime[i].X >= XPos-12) and (JumpSlime[i].X <= XPos+320) then
        PutSprite(MonsterSegm[JumpSlime[i].StartAnim+JumpSlime[i].AnimIndex], JumpSlime[i].X, YPos+JumpSlime[i].Y);
    end;
end;

procedure MoveDrops;
var i : Byte;
begin
  for i := 0 to MaxDrops do begin
    Drop[i].OldX := Drop[i].X; Drop[i].OldY := Drop[i].Y;
    Inc(Drop[i].Y, Drop[i].YSpeed);
    if (Drop[i].Y and 15 = 0) and
       (Level.Setting[Drop[i].X shr 4, Drop[i].Y shr 4+1] = Wall) and
       (Drop[i].YSpeed > 0) then begin
      Drop[i].YSpeed := 0;
      Drop[i].StartAnim := 76;
      Drop[i].AnimIndex := 0;
    end;
    if AnimBkgrDelay and 7 = 0 then begin
      Inc(Drop[i].AnimIndex);
      if Drop[i].AnimIndex = 4 then begin
        Drop[i].AnimIndex := 0;
        if Drop[i].StartAnim = 68 then begin
          Drop[i].StartAnim := 72;
          Drop[i].YSpeed := 1;
        end else if Drop[i].StartAnim = 76 then begin
          Drop[i].Y := Drop[i].StartY;
          Drop[i].StartAnim := 68;
        end;
      end;
    end;
    SetCrashXYWH(Drop[i].X+3, 10, Drop[i].Y+2, 12, Drop[i].CrashNum);
    if (Drop[i].X >= XPos-12) and (Drop[i].X <= XPos+320) then
      PutSprite(MonsterSegm[Drop[i].StartAnim+Drop[i].AnimIndex], Drop[i].X, YPos+Drop[i].Y);
  end;
end;

procedure MoveShots;
var i, X, Y : Word;
begin
  if MaxShots > 0 then
  for i := 1 to MaxShots do begin
    if Shot[i].XSpeed < 0 then X := (Shot[i].X+7) shr 4
     else X := (Shot[i].X+5) shr 4;
    Y := Shot[i].Y shr 4;
    if Shot[i].ShotDelay > 0 then Dec(Shot[i].ShotDelay);
    Shot[i].OldX := Shot[i].X; Shot[i].OldY := Shot[i].Y;
    if ((Level.Setting[X, Y] <> Wall)) and
       (Shot[i].ShotDelay = 0) then Inc(Shot[i].X, Shot[i].XSpeed)
      else if Level.Setting[X, Y] = Wall then begin
        Shot[i].X := Shot[i].StartX;
        Shot[i].ShotDelay := 40;
      end;
    if (Shot[i].ShotDelay = 0) and TestCrash(0, Shot[i].X, 16, Shot[i].Y+6, 3) and
       (not Player.Invulnerable) then begin
      if SoundFX then begin
        ToneOff(5); ToneOn(5, 35, 12);
      end;
      Player.Killed := True;
      Player.StartY := Player.Y;
      Player.XYIndex := 0;
    end;
    if (Shot[i].X >= XPos-12) and (Shot[i].X <= XPos+320) and
       (Shot[i].ShotDelay = 0) then
      PutSprite(ShotSegm[Shot[i].StartAnim], Shot[i].X, YPos+Shot[i].Y);
  end;
end;

procedure DrawMap;
var i, j : Byte;
begin
  FillChar(Mem[ZeroPal:0], 768, 0);
  SetVGAPal(ZeroPal, 0, 0, 256);
  SetScrPos(16, 25);
  MoveModeOn;
  for j := 0 to 10 do
    for i := 0 to 20 do PutBackground(i shl 2+4, j shl 4+25, Level.Map[MapX+i, j]);
  MoveModeOff;
  XMove(4, 25, 4, 235, 84, 200);
  PutSprite(PanelSegm[0], 0, 0);
  YPos := 25;
  PutSprite(Player.Segm[Player.ActAnim+Player.AnimIndex], Player.X, Player.Y+YPos);
  MoveMines;
  MoveBees;
  MoveMushrooms;
  MoveCrawlers;
  MoveBalls;
  MoveSlimes;
  MoveAliens;
  MoveWorms;
  MoveFishes;
  MoveHelis;
  MoveSweeties;
  MoveJumpSlimes;
  MoveDrops;
  YPos := 235;
end;

procedure CheckKeyboardInput;
begin
  Player.OldX := Player.X; Player.OldY := Player.Y;
  if UseJoy then GetJoystick;
  if Player.Helicopter then begin
    if SoundFX and (not Setup.AdLibInst) then begin
      InternalFX := True; InternalFXNum := 2;
    end;
    if (GetKey(ScUp) or (UseJoy and (JoyY < JoyMinY))) and MayGo(1) then begin
      Player.BoringCounter := 0;
      Dec(Player.Y);
    end;
    if (GetKey(ScDown) or (UseJoy and (JoyY > JoyMaxY))) and MayGo(2) then begin
      Player.BoringCounter := 0;
      Inc(Player.Y);
      if Player.Y > 176 then Player.Killed := True;
    end;
    if (GetKey(ScLeft) or (UseJoy and (JoyX < JoyMinX))) and MayGo(3) then begin
      Player.Dir := 3;
      Player.BoringCounter := 0;
      Player.ActAnim := 16;
      Dec(Player.X); Dec(Player.ScrollCheck);
    end;
    if (GetKey(ScRight) or (UseJoy and (JoyX > JoyMaxX))) and MayGo(4) then begin
      Player.Dir := 4;
      Player.BoringCounter := 0;
      Player.ActAnim := 20;
      Inc(Player.X);
      if (Player.ScrollCheck >= 150) and (XPos < 9*320) then begin
        Inc(XPos); Inc(ScrollCounter);
      end else Inc(Player.ScrollCheck);
    end;
    if (GetKey(ScCtrl) and GetKey(ScDown)) or (UseJoy and JoyButton1 and (JoyY > JoyMaxY)) then begin
      if SoundFX and Setup.AdLibInst then ToneOff(4);
      Player.Helicopter := False;
      Player.ActAnim := 12;
    end;
    IncPlayerAnimIndex;
    SetCrashXYWH(Player.X+3, 10, Player.Y+4, 8, 0);
  end else begin
    if (GetKey(ScUp) or (UseJoy and (JoyY < JoyMinY))) and MayGo(1) then begin
      Player.BoringCounter := 0;
      Player.Dir := 1;
      Player.ActAnim := 0;
      Dec(Player.Y);
      IncPlayerAnimIndex;
    end else if (GetKey(ScDown) or (UseJoy and (JoyY > JoyMaxY))) and MayGo(2) then begin
      Player.BoringCounter := 0;
      Player.Dir := 2;
      Player.ActAnim := 0;
      Inc(Player.Y);
      IncPlayerAnimIndex;
    end else if (GetKey(ScLeft) or (UseJoy and (JoyX < JoyMinX))) and MayGo(3) then begin
      CheckBridge;
      Player.BoringCounter := 0;
      Player.Dir := 3;
      Player.ActAnim := 4;
      Dec(Player.X); Dec(Player.ScrollCheck);
      IncPlayerAnimIndex;
      if SoundFX and (not Setup.AdLibInst) and (not Player.Jumping) and
         (not Player.Falling) and ((Player.X and 7) = 0) then begin
        InternalFX := True; InternalFXNum := 5;
      end;
    end else if (GetKey(ScRight) or (UseJoy and (JoyX > JoyMaxX))) and MayGo(4) then begin
      CheckBridge;
      Player.BoringCounter := 0;
      Player.Dir := 4;
      Player.ActAnim := 8;
      Inc(Player.X);
      IncPlayerAnimIndex;
      if (Player.ScrollCheck >= 150) and (XPos < 9*320) then begin
        Inc(XPos); Inc(ScrollCounter);
      end else Inc(Player.ScrollCheck);
      if SoundFX and (not Setup.AdLibInst) and (not Player.Jumping) and
         (not Player.Falling) and ((Player.X and 7) = 0) then begin
        InternalFX := True; InternalFXNum := 5;
      end;
    end;
    if (GetKey(ScCtrl) or
       (UseJoy and JoyButton1)) and (not Player.Jumping) and (not Player.Falling) and MayJump then begin
      if SoundFX and (not Setup.AdLibInst) then begin
        InternalFX := True; InternalFXNum := 4;
        SoundCount := 0; SoundIndex := 0;
      end else if SoundFX then begin
        ToneOff(3); ToneOn(3, 80, 8);
      end;
      Player.BoringCounter := 0;
      Player.JumpStartY := Player.Y;
      if (Player.Dir = 1) or (Player.Dir = 2) then Player.ActAnim := 0
        else if Player.Dir = 3 then begin
          Player.ActAnim := 4;
          Player.AnimIndex := 1;
        end else begin
          Player.ActAnim := 8;
          Player.AnimIndex := 2;
        end;
      Player.Jumping := True;
    end else if ((not GetKey(ScCtrl)) and
                 (not (UseJoy and JoyButton1))) and (Player.Y and 15 = 0) and Player.Jumping then begin
      Player.JumpIndex := 0;
      Player.Jumping := False;
    end;
    SetCrashXYWH(Player.X+3, 10, Player.Y+3, 10, 0);
  end;
  if (GetKey(ScAlt) or (UseJoy and JoyButton2)) and Player.Gun and (not Player.Shooting) and
     (Player.Dir <> 1) and (Player.Dir <> 2) then begin
    if SoundFX and (not Setup.AdLibInst) then begin
      InternalFX := True; InternalFXNum := 3;
      SoundCount := 0; SoundIndex := 0;
    end else if SoundFX then begin
      ToneOff(1); ToneOn(1, 174, 7);
    end;
    Player.Shooting := True;
    Player.ShotIndex := 0;
    SetupCrashAlive(1, 1);
    if Player.Dir = 3 then begin
      if Player.Helicopter then Player.ShotX := Player.X-15
        else Player.ShotX := Player.X+2;
      Player.ShotY := Player.Y;
      Player.ShotOldX := Player.ShotX; Player.ShotOldY := Player.ShotY;
      Player.ShotXSpeed := -3;
      if Player.Helicopter then begin
        Player.ShotStartAnim := 2;
        Player.ActAnim := 16;
      end else begin
        Player.ShotStartAnim := 4;
        Player.ActAnim := 4;
        Player.BoringCounter := 0;
      end;
    end else begin
      Player.ShotX := Player.X+12; Player.ShotY := Player.Y;
      Player.ShotOldX := Player.ShotX; Player.ShotOldY := Player.ShotY;
      Player.ShotXSpeed := 3;
      if Player.Helicopter then begin
        Player.ShotStartAnim := 3;
        Player.ActAnim := 20;
      end else begin
        Player.ShotStartAnim := 4;
        Player.ActAnim := 8;
        Player.BoringCounter := 0;
      end;
    end;
    if Player.Helicopter then SetCrashXYWH(Player.ShotX, 16, Player.ShotY+3, 6, 1)
      else SetCrashXYWH(Player.ShotX, 8, Player.ShotY, 8, 1)
  end;
  if (GetKey(ScLShift) or GetKey(ScRShift)) and GetKey(ScX) then begin
    if SoundFX then begin
      ToneOff(5); ToneOn(5, 35, 12);
    end;
    Player.Killed := True;
    Player.StartY := Player.Y;
    Player.XYIndex := 0;
    Quit := True;
    if SoundFX then ToneOff(4);
  end;
  if GetKey(ScP) then begin
    if Music then StopMod;
    if SoundFX then begin
      ToneOff(4);
      ToneOff(7);
      ToneOff(8);
    end;
    ShowInfos(4);
    if SoundFX and Player.Helicopter then ToneOn(4, 100, 8);
    if Music then ContinueMod;
  end;
  if Player.Cheat then
    if GetKey(ScF1) then begin
      Player.Lives := 99;
      Player.LevelLives := 99;
      MoveModeOff;
      ShowLives;
      MoveModeOn;
    end else if GetKey(ScF2) then Player.Won := True
          else if GetKey(ScF3) then Player.Time := 99
            else if GetKey(ScF4) then begin
              Player.Invulnerable := True;
              Player.InvulnerableCount := 20;
            end else if GetKey(ScF5) then Player.Invulnerable := False
                  else if GetKey(ScF6) then Player.Gun := True
                    else if GetKey(ScF7) then Player.Gun := False
                      else if GetKey(ScF8) then begin
                        if SoundFX then begin
                          ToneOff(4); ToneOn(4, 100, 8);
                        end;
                        Player.Helicopter := True;
                        Player.ActAnim := 20;
                        Player.Falling := False;
                      end else if GetKey(ScF9) then begin
                            Player.Keys[0] := 99;
                            Player.Keys[1] := 99;
                            Player.Keys[2] := 99;
                          end;
  if (GetKey(ScLShift) or GetKey(ScRShift)) and GetKey(ScM) and Setup.SBInst then begin
    if Music then begin
      Music := False;
      StopMod;
    end else begin
          Music := True;
          ContinueMod;
        end;
    SetKey(ScLShift, False);
    SetKey(ScRShift, False);
    SetKey(ScM, False);
  end;
  if (GetKey(ScLShift) or GetKey(ScRShift)) and GetKey(ScS) then begin
    if Setup.AdLibInst then begin
      if SoundFX then begin
        ToneOff(4);
        ToneOff(7);
        ToneOff(8);
        SoundFX := False;
      end else begin
            SoundFX := True;
            if Player.Helicopter then ToneOn(4, 100, 8);
          end;
    end else SoundFX := not SoundFX;
    SetKey(ScLShift, False);
    SetKey(ScRShift, False);
    SetKey(ScS, False);
  end;
  if (GetKey(ScLShift) or GetKey(ScRShift)) and GetKey(ScJ) and Setup.JoyInst then begin
    UseJoy := not UseJoy;
    Delay(300);
    SetKey(ScLShift, False);
    SetKey(ScRShift, False);
    SetKey(ScJ, False);
  end;
  if GetKey(ScEsc) then begin
    if SoundFX then begin
      ToneOff(5); ToneOn(5, 35, 12);
    end;
    Player.Killed := True;
    Player.StartY := Player.Y;
    Player.XYIndex := 0;
  end;
end;

procedure CheckSpriteJumpHit;
var i : Byte;
begin
  for i := 0 to MaxBees do
    if Bee[i].CrashNum = CrashResult then begin
      if SoundFX then begin
        ToneOff(5); ToneOn(5, 35, 12);
      end;
      Bee[i].Killed := True;
      Bee[i].StartY := Bee[i].Y;
      Bee[i].XYIndex := 0;
      Player.Killed := False;
      Player.Shooting := False;
      SetupCrashAlive(CrashResult, 0);
      Player.Score := Player.Score+100;
      ShowScore;
    end;
  for i := 0 to MaxMushrooms do
    if (Mushroom[i].CrashNum = CrashResult) and
       (not Mushroom[i].Jumping) and (not Mushroom[i].Falling) then begin
      if SoundFX then begin
        ToneOff(5); ToneOn(5, 35, 12);
      end;
      Mushroom[i].Killed := True;
      Mushroom[i].StartY := Mushroom[i].Y;
      Mushroom[i].XYIndex := 0;
      Player.Killed := False;
      Player.Shooting := False;
      SetupCrashAlive(CrashResult, 0);
      Player.Score := Player.Score+100;
      ShowScore;
    end;
  for i := 0 to MaxWorms do
    if Worm[i].CrashNum = CrashResult then begin
      if SoundFX then begin
        ToneOff(5); ToneOn(5, 35, 12);
      end;
      Worm[i].Killed := True;
      Worm[i].StartY := Worm[i].Y;
      Worm[i].XYIndex := 0;
      Player.Killed := False;
      Player.Shooting := False;
      SetupCrashAlive(CrashResult, 0);
      Player.Score := Player.Score+100;
      ShowScore;
    end;
  for i := 0 to MaxCrawlers do
    if Crawler[i].CrashNum = CrashResult then begin
      if SoundFX then begin
        ToneOff(5); ToneOn(5, 35, 12);
      end;
      Crawler[i].Killed := True;
      Crawler[i].XYIndex := 0;
      Crawler[i].StartY := Crawler[i].Y;
      Player.Killed := False;
      Player.Shooting := False;
      SetupCrashAlive(CrashResult, 0);
      Player.Score := Player.Score+100;
      ShowScore;
    end;
  for i := 0 to MaxSweeties do
    if Sweety[i].CrashNum = CrashResult then begin
      if SoundFX then begin
        ToneOff(5); ToneOn(5, 35, 12);
      end;
      Sweety[i].Killed := True;
      Sweety[i].XYIndex := 0;
      Sweety[i].StartY := Sweety[i].Y;
      Player.Killed := False;
      Player.Shooting := False;
      SetupCrashAlive(CrashResult, 0);
      Player.Score := Player.Score+100;
      ShowScore;
    end;
end;

procedure CheckSpriteShotHit;
var i : Byte;
begin
  for i := 0 to MaxAliens do
    if Alien[i].CrashNum = CrashResult then begin
      if SoundFX then begin
        ToneOff(5); ToneOn(5, 35, 12);
      end;
      Alien[i].Killed := True;
      Alien[i].XYIndex := 0;
      Alien[i].StartY := Alien[i].Y;
      Player.Shooting := False;
      SetupCrashAlive(CrashResult, 0);
      Player.Score := Player.Score+100;
      ShowScore;
    end;
  for i := 0 to MaxSlimes do
    if Slime[i].CrashNum = CrashResult then begin
      if SoundFX then begin
        ToneOff(5); ToneOn(5, 35, 12);
      end;
      Slime[i].Killed := True;
      Slime[i].StartY := Slime[i].Y;
      Slime[i].XYIndex := 0;
      Player.Shooting := False;
      SetupCrashAlive(CrashResult, 0);
      Player.Score := Player.Score+100;
      ShowScore;
    end;
  for i := 0 to MaxHelis do
    if Heli[i].CrashNum = CrashResult then begin
      if SoundFX then begin
        ToneOff(5); ToneOn(5, 35, 12);
      end;
      Heli[i].Killed := True;
      Heli[i].StartY := Heli[i].Y;
      Heli[i].XYIndex := 0;
      Player.Shooting := False;
      SetupCrashAlive(CrashResult, 0);
      Player.Score := Player.Score+100;
      ShowScore;
    end;
end;

procedure FadeIn(ToPal : Word); assembler;
asm
         push      ds
         cli
         cld
         mov       dx, 3C8h
         xor       al, al
         out       dx, al
         mov       es, ActPal
         mov       di, 0
         mov       ds, ToPal
         mov       si, 0
         mov       cx, 768
  @@1:
         lodsb
         sub       al, 63
         stosb
         loop      @@1
         xor       di, di
         pop       ds
         push      ds
         mov       ds, ZeroPal
         xor       si, si
         mov       cx, 63
  @@2:
         push      cx
         mov       cx, 768
  @@3:
         mov       al, es:[di]
         inc       al
         mov       es:[di], al
         inc       di
         cmp       al, 128
         jb        @@4
         xor       al, al
  @@4:
         mov       ds:[si], al
         inc       si
         loop      @@3
         mov       di, 0
         mov       si, 0
         mov       dx, 3DAh
  @@5:
         in        al, dx
         test      al, 8
         jne       @@5
  @@6:
         in        al, dx
         test      al, 8
         je        @@6
         mov       dx, 3C9h
         mov       cx, 768
         rep       outsb
         xor       si, si
         pop       cx
         loop      @@2
         sti
         pop       ds
end;

procedure FadeOut; assembler;
asm
         push      ds
         cli
         cld
         xor       di, di
         xor       si, si
         mov       ax, ToPal
         push      ax
         mov       es, ax
         mov       ax, ActPal
         mov       ds, ax
         mov       cx, 768
         rep       movsb
         xor       si, si
         pop       ax
         mov       ds, ax
         mov       dx, 3C8h
         xor       al, al
         out       dx, al
         mov       dx, 3C9h
         mov       cx, 63
  @@1:
         push      cx
         mov       cx, 768
  @@2:
         lodsb
         cmp       al, 0
         jz        @@3
         dec       al
         dec       si
         mov       ds:[si], al
         inc       si
  @@3:
         loop      @@2
         xor       si, si
         push      dx
         mov       dx, 3DAh
  @@4:
         in        al, dx
         test      al, 8
         jne       @@4
  @@5:
         in        al, dx
         test      al, 8
         je        @@5
         pop       dx
         mov       cx, 768
         rep       outsb
         xor       si, si
         pop       cx
         loop      @@1
         sti
         pop       ds
end;

procedure Win(X, Y, W, H, FC, BC : Byte; Title : String);
var i, j : Byte;
begin
  TextBackground(BC);
  TextColor(BC);
  for i := Y to Y+H do begin
    GotoXY(X, i);
    for j := X to X+W do Write(' ');
  end;
  TextColor(FC);
  for i := X+1 to X+W-1 do begin
    GotoXY(i, Y);
    Write('═');
    GotoXY(i, Y+H);
    Write('═');
  end;
  for i := Y+1 to Y+H-1 do begin
    GotoXY(X, i);
    Write('║');
    GotoXY(X+W, i);
    Write('║');
  end;
  GotoXY(X, Y); Write('╔');
  GotoXY(X+W, Y); Write('╗');
  GotoXY(X+W, Y+H); Write('╝');
  GotoXY(X, Y+H); Write('╚');
  if Title <> '' then begin
    i := X+W shr 1-Length(Title) shr 1;
    Dec(i);
    GotoXY(i, Y);
    Write('╡');
    Write(Title);
    Write('╞');
  end;
end;

procedure WriteXY(X, Y, FC, BC : Byte; St : String);
begin
  TextBackground(BC);
  TextColor(FC);
  GotoXY(X, Y); Write(St);
end;

procedure SetupJoystick;
var MidX, MidY : Integer;
begin
  ClrScr;
  if not JoystickInstalled then begin
    WriteLn('Joystick was not detected on port one! Use anyway (Y/N)?');
    repeat until GetKey(ScY) or GetKey(ScN);
    if GetKey(ScN) then begin
      UseJoy := False;
      Exit;
    end;
  end;
  UseJoy := True;
  ClrScr;
  Win(11, 8, 60, 5, 15, 3, 'Joystick Calibration');
  WriteXY(13, 9, 14, 3, 'Move joystick to upper left corner and press button one! ');
  WriteXY(13, 11, 14, 3, '   Press ESC if you don''t want to use the joystick!');
  repeat
    if GetKey(ScEsc) then UseJoy := False;
    if UseJoy then GetJoystick;
    JoyMinX := JoyX; JoyMinY := JoyY;
  until JoyButton1 or (not UseJoy);
  WriteXY(13, 9, 14, 3, 'Move joystick to lower right corner and press button two!');
  WriteXY(13, 11, 14, 3, '   Press ESC if you don''t want to use the joystick!');
  repeat
    if GetKey(ScEsc) then UseJoy := False;
    if UseJoy then GetJoystick;
    JoyMaxX := JoyX; JoyMaxY := JoyY;
  until JoyButton2 or (not UseJoy);
  WriteXY(13, 9, 14, 3, 'Move joystick to center position and press button one!   ');
  WriteXY(13, 11, 14, 3, '   Press ESC if you don''t want to use the joystick!');
  repeat
    if GetKey(ScEsc) then UseJoy := False;
    if UseJoy then GetJoystick;
    MidX := JoyX; MidY := JoyY;
  until JoyButton1 or (not UseJoy);
  JoyMinY := JoyMinY+(MidY-JoyMinY) shr 1;
  JoyMaxY := JoyMaxY-(JoyMaxY-MidY) shr 1;
  JoyMinX := JoyMinX+(MidX-JoyMinX) shr 1;
  JoyMaxX := JoyMaxX-(JoyMaxX-MidX) shr 1;
end;

function GetDosVersion : Word; assembler;
asm
         mov       ah, 30h
         int       21h
         mov       bx, ax
         mov       ah, 10
         mul       ah
         add       al, bh
end;

procedure GetSetup;
var f      : file of SetupType;
    Ch     : Char;
    St     : String;
    i      : Byte;
begin
  if ParamCount = 1 then begin
    St := ParamStr(1);
    for i := 1 to Length(St) do St[i] := UpCase(St[i]);
    if (St <> '/?') and (St <> '/V') then begin
      WriteLn;
      WriteLn('The used parameter is invalid!');
      WriteLn('Run "FERRIS /?" for help!');
      WriteLn;
      Halt;
    end;
    if St = '/?' then begin
      WriteLn;
      WriteLn('Parameters: /?   This help');
      WriteLn('----------- /V   Version information');
      WriteLn;
      Halt;
    end;
    if St = '/V' then begin
      WriteLn;
      WriteLn('Ferris - The Wanderer  Copyright (c) 1993 by MEGAHACK');
      WriteLn;
      WriteLn('  - Version 2.00');
      WriteLn('  - Release date: 17/12/1993');
      WriteLn;
      Halt;
    end;
  end;
  if ParamCount > 1 then begin
    WriteLn;
    WriteLn('You have used too many parameters!');
    WriteLn('Only one parameter may be used!');
    WriteLn;
    Halt;
  end;
  if GetDosVersion < 50 then begin
    ClrScr;
    WriteLn('Too old DOS version!');
    WriteLn('DOS 5.0 or newer is required to run this game!');
    WriteLn;
    Halt;
  end;
  if not VGAInst then begin
    ClrScr;
    WriteLn('VGA board was not detected!');
    WriteLn('To run this game a 100% register compatible VGA board is required!');
    WriteLn;
    Halt;
  end;
  if LongInt(GetFreeMemory) shl 4 < 440000 then begin
    ClrScr;
    WriteLn('Not enough free base memory!');
    WriteLn('To run this game at least 580 KB of free base memory are required!');
    WriteLn;
    Halt;
  end;
  if not EMSInst then begin
    ClrScr;
    WriteLn('No EMS manager installed!');
    WriteLn('EMS manager is required to play this game!');
    WriteLn;
    Halt;
  end;
  if EMSVersion < 32 then begin
    ClrScr;
    WriteLn('Version of EMS manager is too old!');
    WriteLn('Version 3.2 or newer is required to run this game!');
    WriteLn;
    Halt;
  end;
  if FreeEMSPages < 24 then begin
    ClrScr;
    WriteLn('Not enough free EMS!');
    WriteLn('To play this game you need at least 384 KB of EMS!');
    WriteLn;
    Halt;
  end;
  Assign(f, 'FERRIS.SET');
  {$I-} Reset(f); {$I+}
  if IOResult = 0 then begin
    Read(f, Setup);
    Close(f);
    Exit;
  end else begin
    WriteLn('Configuration file was not found! Run SETUP.EXE!');
    WriteLn;
    Halt;
  end;
  CursorOn;
end;

procedure Initialize;
var i : LongInt;
    a : Byte;
begin
  IntroShown := False;
  GetIntVec($08, @OldInt8);
  SetIntVec($08, @NewInt8);
  SetCBreak(False);
  CheckBreak := False;
  InitNGraph(N320x200, 84);
  if Setup.Use50Hz then Set50Hz;
  ToPal := MemAlloc(768);
  ZeroPal := MemAlloc(768);
  EMSHandle := EMSAlloc(24);
  Player.StartAnim[0] := 235;
  Player.StartAnim[1] := 239;
  Player.StartAnim[2] := 243;
  Player.StartAnim[3] := 247;
  Player.StartAnim[4] := 251;
  Player.StartAnim[5] := 254;
  Player.AnimIndex := 0;
  Player.AnimDelay := 0;
  Player.ActAnim := 12;
  Player.Dir := 4;
  Player.Falling := False;
  Player.FallDelay := 0;
  Player.Jumping := False;
  Player.JumpIndex := 0;
  Player.JumpStartY := Player.Y;
  Player.Gun := False;
  Player.Helicopter := False;
  for i := 0 to 50 do Player.JumpSinus[i] := Round(Sin((i/1.1)/180*Pi)*68);
  Player.BoringCounter := 0;
  Player.Killed := False;
  Player.Won := False;
  FillChar(Player.Keys, SizeOf(Player.Keys), 0);
  Player.Score := 0;
  Player.Lives := 5;
  Player.Time := 99;
  Player.TimeDelay := 100;
  Player.Invulnerable := False;
  Player.InvulnerableCount := 20;
  Player.Shooting := False;
  Player.ShotIndex := 0;
  Player.Cheat := False;
  LevelNum := 0;
  TransferBackgrounds;
  LoadPalette('FERRIS_0.PAL', ActPal);
  SetVGAPal(ActPal, 0, 0, 256);
  MapX := 1;
  ScrollIndex := 0;
  Randomize;
  XPos := 16; YPos := 235;
  ScrollCounter := 0;
  FillChar(AnimBkgr, SizeOf(AnimBkgr), 0);
  FillChar(MaxAnimBkgrs, SizeOf(MaxAnimBkgrs), 0);
  AnimBkgrDelay := 0;
  FillChar(Bridge, SizeOf(Bridge), 0);
  MaxBridges := 0;
  BridgeIndex := 0;
  BridgeMeltDelay := 0;
  for i := 0 to 179 do begin
    Player.ShotYTable[i] := Round(Sin(i*2/180*Pi)*9);
    MineXY[i, 0] := Round(Cos(i*2/180*Pi)*45);
    MineXY[i, 1] := Round(Sin(i*2/180*Pi)*47);
    BeeY[i] := Round(Sin(i*4/180*Pi)*8);
    FishY[i] := Round(Sin(i*4/180*Pi)*40)-40;
    HeliY[i] := Round(Sin(i*2/180*Pi)*36);
  end;
  for i := 0 to 22 do KillY[i] := Round(-Sin((i/180*Pi)*8)*4);
  for i := 1 to 30 do begin
    Mine[i].Killed := True;
    Mine[i].StartAnim := 24;
    Mine[i].AnimIndex := Random(4);
    Mine[i].XYIndex := Random(180);
    Bee[i].Killed := True;
    Bee[i].StartAnim := 0;
    Bee[i].AnimIndex := Random(4);
    Bee[i].XYIndex := Random(180);
    Mushroom[i].Killed := True;
    Mushroom[i].StartAnim := 4;
    Mushroom[i].AnimIndex := Random(4);
    Mushroom[i].Jumping := False;
    Mushroom[i].Falling := False;
    Crawler[i].Killed := True;
    Crawler[i].StartAnim := 28;
    Crawler[i].AnimIndex := Random(4);
    if Random(2) = 0 then Crawler[i].XSpeed := 1
      else Crawler[i].XSpeed := -1;
    Ball[i].Killed := True;
    Ball[i].StartAnim := 44;
    Ball[i].AnimIndex := Random(4);
    Ball[i].Jumping := False;
    Ball[i].Falling := False;
    Slime[i].Killed := True;
    Slime[i].StartAnim := 20;
    Slime[i].AnimIndex := Random(4);
    Slime[i].Falling := False;
    if Random(2) = 0 then Slime[i].XSpeed := 1
      else Slime[i].XSpeed := -1;
    Slime[i].YSpeed := 0;
    Alien[i].Killed := True;
    Alien[i].AnimIndex := Random(4);
    if Random(2) = 0 then begin
      Alien[i].XSpeed := 1;
      Alien[i].StartAnim := 16;
    end else begin
      Alien[i].XSpeed := -1;
      Alien[i].StartAnim := 12;
    end;
    Worm[i].Killed := True;
    Worm[i].StartAnim := 8;
    Worm[i].AnimIndex := Random(4);
    Worm[i].Falling := False;
    Worm[i].YSpeed := 0;
    Worm[i].Falling := False;
    Fish[i].Killed := True;
    Fish[i].StartAnim := 32;
    Fish[i].AnimIndex := Random(4);
    Fish[i].XYIndex := Random(180);
    Heli[i].Killed := True;
    Heli[i].StartAnim := 40;
    Heli[i].AnimIndex := Random(4);
    Heli[i].XYIndex := Random(180);
    Heli[i].Shooting := False;
    Sweety[i].Killed := True;
    if Random(2) = 0 then begin
      Sweety[i].StartAnim := 48;
      Sweety[i].XSpeed := -1;
    end else begin
      Sweety[i].StartAnim := 52;
      Sweety[i].XSpeed := 1;
    end;
    Sweety[i].AnimIndex := Random(4);
    Sweety[i].YSpeed := 0;
    JumpSlime[i].Killed := False;
    JumpSlime[i].AnimIndex := 0;
    JumpSlime[i].StartAnim := 60;
    JumpSlime[i].XSpeed := 1;
    Drop[i].Killed := False;
    Drop[i].AnimIndex := 0;
    Drop[i].StartAnim := 68;
    Drop[i].YSpeed := 0;
  end;
  MaxMines := 0;
  MaxBees := 0;
  MaxMushrooms := 0;
  MaxCrawlers := 0;
  MaxBalls := 0;
  MaxSlimes := 0;
  MaxAliens := 0;
  MaxWorms := 0;
  MaxSweeties := 0;
  MaxJumpSlimes := 0;
  MaxDrops := 0;
  MaxFishes := 0;
  MaxHelis := 0;
  MaxShots := 0;
  MaxCrumbleWalls := 0;
  MaxSteams := 0;
  for i := 1 to 50 do begin
    CrumbleWall[i].AnimDelay := 0;
    Steam[i].AnimDelay := 0;
  end;
  BigMonster.Loaded := False;
  Quit := False;
  if Setup.SBInst then Music := True
    else Music := False;
  SoundFX := True;
  LevelMusic := 8;
  Assign(HiScoreFile, 'FERRIS.HSC');
  {$I-} Reset(HiScoreFile); {$I+}
  if IOResult = 0 then Read(HiScoreFile, HiScore)
    else for i := 1 to 15 do begin
      HiScore[i].Name := 'MEGAHACK 1993';
      Hiscore[i].Level := 16-i;
      HiScore[i].Score := (16-i)*10000;
    end;
  if Setup.AdLibInst then begin
    WriteAdLib(8, 0);
    ResetAdLib;
    LoadFX('FERRIS.SND');
    SetFXToChannel(0, 0); { Collect on channel 0     }
    SetFXToChannel(1, 1); { Shoot on channel 1       }
    SetFXToChannel(2, 2); { End of jump on channel 2 }
    SetFXToChannel(3, 3); { Jump on channel 3        }
    SetFXToChannel(4, 4); { Helicopter on channel 4  }
    SetFXToChannel(5, 5); { Shot hit on channel 5    }
    SetFXToChannel(6, 6); { Walk on channel 6        }
  end;
  SoundCount := 0; SoundIndex := 0;
  InternalFX := False;
  if Setup.SBInst then InitMT(Setup.SBIOAddr, Setup.SBIRQ, Setup.DMACh, 0, Setup.Samplerate);
end;

procedure Reinitialize;
var i : Word;
    a : Byte;
begin
  ClearAllKeys;
  Player.AnimIndex := 0;
  Player.AnimDelay := 0;
  Player.ActAnim := 12;
  Player.Dir := 4;
  Player.Falling := False;
  Player.FallDelay := 0;
  Player.Jumping := False;
  Player.JumpIndex := 0;
  Player.JumpStartY := Player.Y;
  Player.Gun := False;
  Player.Helicopter := False;
  if SoundFX then ToneOff(4);
  Player.BoringCounter := 0;
  Player.Killed := False;
  Player.Won := False;
  Player.Time := 99;
  Player.TimeDelay := 100;
  Player.Invulnerable := False;
  Player.InvulnerableCount := 20;
  Player.Shooting := False;
  Player.ShotIndex := 0;
  FillChar(Player.Keys, SizeOf(Player.Keys), 0);
  MapX := 1;
  ScrollIndex := 0;
  XPos := 16; YPos := 235;
  ScrollCounter := 0;
  FillChar(AnimBkgr, SizeOf(AnimBkgr), 0);
  FillChar(MaxAnimBkgrs, SizeOf(MaxAnimBkgrs), 0);
  AnimBkgrDelay := 0;
  FillChar(Bridge, SizeOf(Bridge), 0);
  MaxBridges := 0;
  BridgeIndex := 0;
  BridgeMeltDelay := 0;
  for i := 1 to 30 do begin
    Mine[i].Killed := True;
    Mine[i].StartAnim := 24;
    Mine[i].AnimIndex := Random(4);
    Mine[i].XYIndex := Random(180);
    Bee[i].Killed := True;
    Bee[i].StartAnim := 0;
    Bee[i].AnimIndex := Random(4);
    Bee[i].XYIndex := Random(180);
    Mushroom[i].Killed := True;
    Mushroom[i].StartAnim := 4;
    Mushroom[i].AnimIndex := Random(4);
    Mushroom[i].Jumping := False;
    Mushroom[i].Falling := False;
    Crawler[i].Killed := True;
    Crawler[i].StartAnim := 28;
    Crawler[i].AnimIndex := Random(4);
    if Random(2) = 0 then Crawler[i].XSpeed := 1
      else Crawler[i].XSpeed := -1;
    Ball[i].Killed := True;
    Ball[i].StartAnim := 44;
    Ball[i].AnimIndex := Random(4);
    Ball[i].Jumping := False;
    Ball[i].Falling := False;
    Slime[i].Killed := True;
    Slime[i].StartAnim := 20;
    Slime[i].AnimIndex := Random(4);
    Slime[i].Falling := False;
    if Random(2) = 0 then Slime[i].XSpeed := 1
      else Slime[i].XSpeed := -1;
    Slime[i].YSpeed := 0;
    Alien[i].Killed := True;
    Alien[i].AnimIndex := Random(4);
    if Random(2) = 0 then begin
      Alien[i].XSpeed := 1;
      Alien[i].StartAnim := 16;
    end else begin
      Alien[i].XSpeed := -1;
      Alien[i].StartAnim := 12;
    end;
    Worm[i].Killed := True;
    Worm[i].StartAnim := 8;
    Worm[i].AnimIndex := Random(4);
    Worm[i].Falling := False;
    Fish[i].Killed := True;
    Fish[i].StartAnim := 32;
    Fish[i].AnimIndex := Random(4);
    Fish[i].XYIndex := Random(180);
    Heli[i].Killed := True;
    Heli[i].StartAnim := 40;
    Heli[i].AnimIndex := Random(4);
    Heli[i].XYIndex := Random(180);
    Heli[i].Shooting := False;
    Sweety[i].Killed := True;
    if Random(2) = 0 then begin
      Sweety[i].StartAnim := 48;
      Sweety[i].XSpeed := -1;
    end else begin
      Sweety[i].StartAnim := 52;
      Sweety[i].XSpeed := 1;
    end;
    Sweety[i].AnimIndex := Random(4);
    Sweety[i].YSpeed := 0;
    JumpSlime[i].Killed := False;
    JumpSlime[i].AnimIndex := 0;
    JumpSlime[i].StartAnim := 60;
    JumpSlime[i].XSpeed := 1;
    Drop[i].Killed := False;
    Drop[i].AnimIndex := 0;
    Drop[i].StartAnim := 68;
    Drop[i].YSpeed := 0;
  end;
  MaxMines := 0;
  MaxBees := 0;
  MaxMushrooms := 0;
  MaxCrawlers := 0;
  MaxBalls := 0;
  MaxSlimes := 0;
  MaxAliens := 0;
  MaxSweeties := 0;
  MaxJumpSlimes := 0;
  MaxDrops := 0;
  MaxWorms := 0;
  MaxFishes := 0;
  MaxHelis := 0;
  MaxShots := 0;
  MaxCrumbleWalls := 0;
  MaxSteams := 0;
  for i := 1 to 50 do begin
    CrumbleWall[i].AnimDelay := 0;
    Steam[i].AnimDelay := 0;
  end;
  if SoundFX then ToneOff(4);
  SoundCount := 0; SoundIndex := 0;
  InternalFX := False;
end;

procedure Done;
var i : Byte;
begin
  {$I-}
  Rewrite(HiScoreFile);
  Write(HiScoreFile, HiScore);
  Close(HiScoreFile);
  {$I+}
  NoSound;
  if Setup.AdLibInst then ClearAllChannels;
  DeAlloc(ToPal);
  DeAlloc(ZeroPal);
  DeAlloc(ActPal);
  EMSDeAlloc(EMSHandle);
  for i := 0 to 47 do DisposeSprite(Player.Segm[i]);
  for i := 0 to 79 do DisposeSprite(MonsterSegm[i]);
  for i := 0 to 4 do DisposeSprite(ShotSegm[i]);
  for i := 0 to 40 do DisposeSprite(FontSegm[i]);
  for i := 0 to 4 do DisposeSprite(PanelSegm[i]);
  DisposeSprite(MouseSegm);
  DeAlloc(YTable);
  DisposeCrash;
  SetIntVec($08, @OldInt8);
  DisposeKeyboard;
  StandardVideoMode($03);
  TextColor(DarkGray); TextBackground(Black);
  for i := 2 to 79 do begin
    GotoXY(i, 1); Write('─');
    GotoXY(i, 13); Write('─');
  end;
  for i := 2 to 12 do begin
    GotoXY(1, i); Write('│');
    GotoXY(80, i); Write('│');
  end;
  GotoXY(1, 1); Write('┌');
  GotoXY(80, 1); Write('┐');
  GotoXY(1, 13); Write('└');
  GotoXY(80, 13); Write('┘');
  GotoXY(1, 3); Write('╞');
  GotoXY(80, 3); Write('╡');
  GotoXY(1, 8); Write('├');
  GotoXY(80, 8); Write('┤');
  for i := 2 to 79 do begin
    GotoXY(i, 3); Write('═');
    GotoXY(i, 8); Write('─');
  end;
  TextColor(LightCyan);
  GotoXY(4, 2); Write('FERRIS - The Wanderer                       Copyright (c) 1993 by MEGAHACK');
  TextColor(Cyan);
  GotoXY(4, 4); Write('If you want to contact us, use one of the ways shown below. We are new and');
  GotoXY(4, 5); Write('      that''s why we are glad about every single message we recieve.');
  GotoXY(4, 6); Write('Especially messages from foreign countries (we are Germans) are apreciated!');
  GotoXY(4, 7); Write('          ...we want to know how wide this game gets spread!!!');
  TextColor(LightCyan);
  GotoXY(4, 9);  Write('E-mail:                     Snail-mail:                   FAX:');
  TextColor(LightBlue);
  GotoXY(4, 10); Write('[1993 contact details omitted]');
  GotoXY(4, 11); Write('[1993 contact details omitted]');
  GotoXY(4, 12); Write('[1993 contact details omitted]');
  TextColor(LightCyan);
  GotoXY(62, 11); Write('[1993 contact details omitted]');
  GotoXY(1, 15);
  WriteLn;
  SetCBreak(True);
  CheckBreak := True;
  Halt;
end;

procedure WriteHiScores(DoPoll : Boolean; Y : Word);
var a, b, i : Byte;
begin
  b := 0;
  for i := 1 to 15 do begin
    Str(i, St);
    if i < 10 then St := ' '+St;
    WriteNText(33, Y+(i-1)*10+26, 32+b, 255, St);
    WriteNText(73, Y+(i-1)*10+26, 32+b, 255, HiScore[i].Name);
    if DoPoll and Setup.SBInst then MTPoll;
    Str(HiScore[i].Level, St);
    if HiScore[i].Level < 10 then St := ' '+St;
    WriteNText(198, Y+(i-1)*10+26, 32+b, 255, St);
    Str(HiScore[i].Score, St);
    if Length(St) <= 5 then for a := 0 to 5-Length(St) do St := ' '+St;
    WriteNText(239, Y+(i-1)*10+26, 32+b, 255, St);
    if b < 15 then Inc(b);
  end;
end;

procedure EnterHiScore;
var i, a : Word;
begin
  i := 15;
  if Player.Score >= HiScore[15].Score then begin
    while (HiScore[i].Score < Player.Score) and (i > 0) do Dec(i);
    Inc(i);
    for a := 15 downto i do HiScore[a+1] := HiScore[a];
  end;
  if Player.Score < HiScore[15].Score then i := 16;
  FadeOut;
  SetScrPos(0, 0);
  SetSplit(400);
  PelPanSplit;
  ShowPIC(0, 1);
  WriteHiScores(False, 0);
  if i < 16 then begin
    Stripe(73, ((i-1)*10)+26, 215, 8, 0);
    HiScore[i].Level := LevelNum;
    HiScore[i].Score := Player.Score;
    Str(LevelNum, St);
    if LevelNum < 10 then St := ' '+St;
    WriteNText(198, ((i-1)*10)+26, 144, 255, St);
    Str(Player.Score, St);
    if Length(St) <= 5 then for a := 0 to 5-Length(St) do St := ' '+St;
    WriteNText(239, ((i-1)*10)+26, 144, 255, St);
    HiScore[i].Name := '             ';
    FadeIn(ActPal);
    RestoreInt9;
    a := 1;
    repeat
      Stripe(73+((a-1) shl 3), ((i-1)*10)+32, 8, 2, 144);
      Ch := ReadKey;
      Stripe(73+((a-1) shl 3), ((i-1)*10)+32, 8, 2, 0);
      case Ch of
        #32..#254 : if a < 14 then begin
                      HiScore[i].Name[a] := Ch;
                      WriteNText(73+((a-1) shl 3), ((i-1)*10)+26, 144, 255, Ch);
                      Inc(a);
                    end;
        #8        : if a > 1 then begin
                      Dec(a);
                      HiScore[i].Name[a] := ' ';
                      Stripe(73+((a-1) shl 3), ((i-1)*10)+26, 8, 8, 0);
                    end;
      end;
    until Ch = #13;
    ClearInt9;
    if HiScore[i].Name = '             ' then HiScore[i].Name := 'FERRIS';
    WriteNText(73, ((i-1)*10)+26, 144, 255, HiScore[i].Name);
    Delay(1500);
  end else begin
    FadeIn(ActPal);
    repeat if UseJoy then GetJoystick; until (Port[$60] < $80) or (JoyButton1 and UseJoy) or (JoyButton2 and UseJoy);
  end;
end;

procedure EndingSequence;
var f          : file;
    Desc       : String[8];
    Count      : Word;
    Offs       : LongInt;
    Size       : array[0..45] of Word;
    Segm       : Word;
    EndSeqSegm : array[0..45] of Pointer;
    i          : Word;
    ActAnim    : Byte;
begin
  Assign(f, 'FERRIS.SPR');  { Load ENDSEQ.SPR }
  {$I-} Reset(f, 1); {$I+}
  if IOResult <> 0 then MissingFile('FERRIS.SPR');
  Seek(f, EndSeqOffset);
  Mem[Seg(Desc):Ofs(Desc)] := 8;
  BlockRead(f, Mem[Seg(Desc):Ofs(Desc)+1], 8);
  BlockRead(f, Count, 2);
  Offs := Count shl 1+10+EndSeqOffset;
  for i := 0 to 45 do BlockRead(f, Size[i], 2);
  Seek(f, Offs);
  for i := 0 to 45 do begin
    Segm := MemAlloc(Size[i]);
    BlockRead(f, Mem[Segm:0], Size[i]);
    EndSeqSegm[i] := Ptr(Segm, 0);
  end;
  Close(f);
  SetScrPos(0, 0);
  SetSplit(400);
  ShowPIC(0, 3);
  XMove(0, 0, 0, 200, 80, 200);
  PutSprite(EndSeqSegm[0], 70, 110);
  WriteNText(4, 180, 100, 255, 'Well...you did it! Hope you enjoyed it!');
  FadeIn(ActPal);
  for i := 0 to 11 do begin
    Delay(100);
    WaitVRetrace;
    XMove(70 shr 2, 310, 70 shr 2, 110, 5, 16);
    PutSprite(EndSeqSegm[i], 70, 110);
  end;
  XBar(0, 180, 80, 8, 0);
  WriteNText(56, 180, 100, 255, 'Ferris will go to bed now!');
  ActAnim := 12;
  for i := 0 to 115 do begin
    WaitVRetrace;
    XMove((74+i) shr 2, 310-i div 10, (74+i) shr 2, 110-i div 10, 5, 16);
    PutSprite(EndSeqSegm[ActAnim], 75+i, 110-i div 10);
    PutSprite(EndSeqSegm[11], 70, 110);
    Inc(ActAnim);
    if ActAnim = 15 then ActAnim := 12;
    if Setup.AdLibInst then begin
      ToneOff(6);
      ToneOn(6, 167, 5);
    end;
  end;
  XMove((74+i) shr 2, 310-i div 10, (74+i) shr 2, 110-i div 10, 5, 16);
  PutSprite(EndSeqSegm[44], 191, 94);
  PutSprite(EndSeqSegm[44], 191, 294);
  XBar(0, 180, 80, 8, 0);
  WriteNText(48, 180, 100, 255, 'Oh...yeah, the cheat mode...');
  for i := 15 to 22 do begin
    Delay(200);
    WaitVRetrace;
    XMove(70 shr 2, 310, 70 shr 2, 110, 5, 16);
    PutSprite(EndSeqSegm[i], 70, 110);
  end;
  ActAnim := 23;
  for i := 0 to 107 do begin
    WaitVRetrace;
    WaitVRetrace;
    XMove((70+i) shr 2, 310-i div 10, (70+i) shr 2, 110-i div 10, 5, 17);
    PutSprite(EndSeqSegm[ActAnim], 71+i, 110-i div 10);
    if i and 7 = 0 then begin
      Inc(ActAnim);
      if Setup.AdLibInst then begin
        ToneOff(6);
        ToneOn(6, 147, 17);
      end;
    end;
    if ActAnim = 27 then ActAnim := 23;
  end;
  PutSprite(EndSeqSegm[45], 191, 94);
  PutSprite(EndSeqSegm[45], 191, 294);
  XMove((70+i) shr 2, 310-i div 10, (70+i) shr 2, 110-i div 10, 5, 17);
  PutSprite(EndSeqSegm[27], 177, 100);
  XBar(0, 180, 80, 8, 0);
  WriteNText(4, 180, 100, 255, 'press P type F E R R I S and use F1-F9!');
  for i := 27 to 30 do begin
    Delay(350);
    WaitVRetrace;
    XMove(177 shr 2, 300, 177 shr 2, 100, 5, 16);
    PutSprite(EndSeqSegm[i], 177, 100);
  end;
  ActAnim := 31;
  for i := 0 to 14 do begin
    WaitVRetrace;
    WaitVRetrace;
    XMove((177+i) shr 2, 300, (177+i) shr 2, 100, 5, 17);
    PutSprite(EndSeqSegm[ActAnim], 178+i, 100);
    if i and 7 = 0 then begin
      Inc(ActAnim);
      if Setup.AdLibInst then begin
        ToneOff(6);
        ToneOn(6, 147, 17);
      end;
    end;
    if ActAnim = 35 then ActAnim := 31;
  end;
  PutSprite(EndSeqSegm[43], 200, 97);
  PutSprite(EndSeqSegm[43], 200, 297);
  ActAnim := 35;
  for i := 0 to 20 do begin
    WaitVRetrace;
    WaitVRetrace;
    XMove((192+i) shr 2, 300+i shr 2, (192+i) shr 2, 100+i shr 2, 5, 17);
    PutSprite(EndSeqSegm[ActAnim], 193+i, 101+i shr 2);
    PutSprite(EndSeqSegm[39], 219, 109);
    if i and 7 = 0 then Inc(ActAnim);
    if ActAnim = 39 then ActAnim := 35;
  end;
  XMove((192+i) shr 2, 300+i shr 2, (192+i) shr 2, 100+i shr 2, 5, 17);
  PutSprite(EndSeqSegm[39], 219, 109);
  PutSprite(EndSeqSegm[40], 235, 109);
  Delay(1500);
  PutSprite(EndSeqSegm[41], 227, 95);
  PutSprite(EndSeqSegm[42], 243, 95);
  XBar(0, 180, 80, 8, 0);
  WriteNText(24, 180, 100, 255, 'And now...punch a key! Bye, bye!!!');
  repeat if UseJoy then GetJoystick; until (Port[$60] < $80) or (JoyButton1 and UseJoy) or (JoyButton2 and UseJoy);
  for i := 0 to 45 do DisposeSprite(EndSeqSegm[i]);
  EnterHiScore;
end;

procedure MainMenu;
var X, Y      : Word;
    i, a, b   : Word;
    Password  : String[9];
begin
  SetScrPos(0, 0);
  if Setup.SBInst then LoadMOD('FERRIS_0.MUS'+#0);
{  IntroShown := True;}
  if not IntroShown then begin
    FillChar(Mem[ZeroPal:0], 768, 0);
    WaitVRetrace;
    SetVGAPal(ZeroPal, 0, 0, 256);
    XBar(0, 0, 80, 400, 0);
    DeAlloc(ActPal);
    LoadPalette('FERRIS_1.PAL', ActPal);
    WaitVRetrace;
    SetVGAPal(ActPal, 0, 0, 256);
    DeAlloc(ActPal);
    LoadPalette('FERRIS_0.PAL', ActPal);
    SetScrPos(0, 200);
    if Setup.SBInst then begin
      PlayMOD;
      MTPoll;
    end;
    for i := 0 to 100 do begin
      WaitVRetrace;
      if Setup.SBInst then MTPoll;
    end;
    ShowPIC(0, 4);
    SetScrPos(0, 0);
    if Setup.SBInst then MTPoll;
    ShowPIC(200*84, 5);
    if Setup.SBInst then MTPoll;
    for i := 0 to 150 do begin
      WaitVRetrace;
      if Setup.SBInst then MTPoll;
    end;
    SetScrPos(0, 200);
    for i := 0 to 50 do begin
      if Setup.SBInst then MTPoll; WaitVRetrace;
    end;
    if Setup.SBInst then MTPoll;
    WaitVRetrace;
    FillChar(Mem[ZeroPal:0], 768, 0);
    SetVGAPal(ZeroPal, 0, 0, 256);
    if Setup.SBInst then MTPoll;
    XBar(0, 200, 80, 200, 0);
    SetVGAPal(ActPal, 0, 0, 256);
  end else if Setup.SBInst then PlayMOD;
  if Setup.SBInst then MTPoll;
  SetSplit(400);
  PelPanSplit;
  repeat
    LevelNum := 0;
    MoveModeOff;
    repeat
      X := 160; Y := 100;
      if Setup.SBInst then MTPoll;
      ShowPIC(0, 0);
      if not IntroShown then for i := 200 downto 0 do begin
        if Setup.SBInst then MTPoll;
        Inline($FA);
        SetScrPos(0, i);
        Inline($FB);
        IntroShown := True;
      end;
      XMove(0, 0, 0, 200, 80, 200);
      if Setup.SBInst then MTPoll;
      WaitVRetrace;
      SetVGAPal(ActPal, 0, 0, 256);
      repeat
        if UseJoy then GetJoystick;
        if Setup.SBInst then MTPoll;
        WaitVRetrace;
        XMove(X shr 2, 200+Y, X shr 2, Y, 4, 16);
        if (GetKey(ScUp) or (UseJoy and (JoyY < JoyMinY))) and (Y > 10) then Dec(Y);
        if (GetKey(ScDown) or (UseJoy and (JoyY > JoyMaxY))) and (Y < 179) then Inc(Y);
        if (GetKey(ScLeft) or (UseJoy and (JoyX < JoyMinX))) and (X > 10) then Dec(X);
        if (GetKey(ScRight) or (UseJoy and (JoyX > JoyMaxX))) and (X < 298) then Inc(X);
        if (GetKey(ScLShift) or GetKey(ScRShift)) and GetKey(ScJ) and UseJoy then begin
          SetKey(ScLShift, False);
          SetKey(ScRShift, False);
          Delay(200);
          UseJoy := not UseJoy;
        end;
        PutSprite(MouseSegm, X, Y);
      until (GetKey(ScCtrl) or GetKey(ScAlt) or (JoyButton1 and UseJoy) or (JoyButton2 and UseJoy)) and
            (((X >= 113) and (X <= 208) and (Y >= 57) and (Y <= 67)) or
             ((X >= 144) and (X <= 169) and (Y >= 72) and (Y <= 84)) or
             ((X >= 124) and (X <= 196) and (Y >= 38) and (Y <= 50)));
      if (X >= 113) and (X <= 208) and (Y >= 57) and (Y <= 67) then begin
        if Setup.SBInst then MTPoll;
        ShowPIC(200*84, 1);
        WriteHiScores(True, 200);
        for i := 0 to 200 do begin
          SetScrPos(0, i);
          if Setup.SBInst then MTPoll;
        end;
        repeat
          WaitVRetrace;
          if Setup.SBInst then MTPoll;
          if UseJoy then GetJoystick;
        until (Port[$60] < $80) or (JoyButton1 and UseJoy) or (JoyButton2 and UseJoy);
        ShowPic(0, 0);
        for i := 200 downto 0 do begin
          SetScrPos(0, i);
          if Setup.SBInst then MTPoll;
        end;
        if Setup.SBInst then MTPoll;
        XMove(0, 0, 0, 200, 80, 200);
      end;
      if (X >= 144) and (X <= 169) and (Y >= 72) and (Y <= 84) then begin
        if Setup.SBInst then begin
          StopMod;
          FreeMOD;
          UnInitMT;
        end;
        FadeOut;
        DisposeSprite(MouseSegm);
        Done;
      end;
    until ((X >= 124) and (X <= 196) and (Y >= 38) and (Y <= 50));
    if Setup.SBInst then begin
      StopMod;
      FreeMOD;
      UninitMT;
    end;
    FadeOut;
    ShowPIC(0, 2);
    FadeIn(ActPal);
    RestoreInt9;
    a := 1;
    St := '         ';
    repeat
      if a < 10 then Stripe(123+((a-1) shl 3), 107, 8, 2, 32);
      Ch := UpCase(ReadKey);
      if a < 10 then Stripe(123+((a-1) shl 3), 107, 8, 2, 0);
      case Ch of
        #65..#90 : if a < 10 then begin
                     St[a] := Ch;
                     WriteNText(123+((a-1) shl 3), 101, 32, 0, Ch);
                     Inc(a);
                   end;
        #8        : if a > 1 then begin
                      Dec(a);
                      St[a] := ' ';
                      WriteNText(123+((a-1) shl 3), 101, 32, 0, ' ');
                    end;
      end;
    until Ch = #13;
    ClearInt9;
    for i := 1 to 27 do begin
      Password := '         ';
      for a := 1 to Length(Passwords[i]) do Password[a] := Chr(155-Ord(Passwords[i, a])+a);
      if St = Password then LevelNum := i;
      if LevelNum = 27 then begin
        FadeOut;
        EndingSequence;
        FadeOut;
      end;
    end;
  until LevelNum <> 27;
  if Setup.SBInst then begin
    InitMT(Setup.SBIOAddr, Setup.SBIRQ, Setup.DMACh, 0, Setup.Samplerate);
    if LevelNum = 0 then LoadMOD('FERRIS_1.MUS'+#0)
      else if LevelNum = 26 then LoadMOD('FERRIS_7.MUS'+#0)
        else LoadMod(ModNames[Random(6)+1]+#0);
  end;
  FadeOut;
  SetSplit(351);
  PelPanSplit;
end;

procedure LoadBeeMonster;
var Size  : array[0..6] of Word;
    Segm  : Word;
    Count : Word;
    f     : file;
begin
  Assign(f, 'FERRIS.SPR');  { Load BEE.SPR }
  {$I-} Reset(f, 1); {$I+}
  if IOResult <> 0 then MissingFile('FERRIS.SPR');
  Seek(f, BeeOffset+8); { "+8" : Kennung nicht beachten! }
  BlockRead(f, Count, 2);
  for i := 0 to 6 do BlockRead(f, Size[i], 2);
  Seek(f, Count shl 1+10+BeeOffset);
  for i := 0 to 6 do begin
    Segm := MemAlloc(Size[i]);
    BlockRead(f, Mem[Segm:0], Size[i]);
    BigMonsterSegm[i] := Ptr(Segm, 0);
  end;
  Close(f);
end;

procedure DisposeBeeMonster;
begin
  for i := 0 to 6 do DisposeSprite(BigMonsterSegm[i]);
end;

procedure InitBeeMonster;
begin
  if Setup.AdLibInst then SetFXToChannel(7, 7); { Sound of Monsterbee to channel 7 }
  BigMonster.Killed := False;
  BigMonster.Loaded := True;
  BigMonster.Visible := False;
  BigMonster.X := 9*320+240; BigMonster.Y := 70;
  BigMonster.OldX := BigMonster.X; BigMonster.OldY := BigMonster.Y;
  BigMonster.StartX := BigMonster.X; BigMonster.StartY := BigMonster.Y;
  BigMonster.AnimIndex := 0; BigMonster.AnimDir := 1;
  BigMonster.AnimDelay := 0;
  BigMonster.XYIndex := 0;
  BigMonster.XSpeed := 0; BigMonster.YSpeed := 0;
  BigMonster.Hits := 0;
  BigMonster.NoMoveDelay := 0;
  BigMonster.Size := 0;
end;

procedure MoveBeeMonster;
begin
  if SoundFX and BigMonster.Visible then ToneOn(7, 24, 12);
  BigMonster.OldX := BigMonster.X; BigMonster.OldY := BigMonster.Y;
  if not BigMonster.Killed then begin
    if BigMonster.XYIndex < 179 then Inc(BigMonster.XYIndex)
      else BigMonster.XYIndex := 0;
    BigMonster.Y := BigMonster.StartY+BeeY[BigMonster.XYIndex];
    if XPos >= 9*320 then begin
      BigMonster.Visible := True;
      if (Random(60) = 0) and (BigMonster.XSpeed = 0) and
         (BigMonster.NoMoveDelay > 2) and (BigMonster.Size = 3) then BigMonster.XSpeed := -8;
      BigMonster.X := BigMonster.X+BigMonster.XSpeed;
      if BigMonster.X < XPos+100 then BigMonster.XSpeed := 3;
      if BigMonster.X >= BigMonster.StartX then begin
        BigMonster.XSpeed := 0;
        BigMonster.X := BigMonster.StartX;
      end;
    end;
    Inc(BigMonster.AnimDelay);
    if BigMonster.AnimDelay = 10 then begin
      BigMonster.AnimDelay := 0;
      if (BigMonster.Size > 0) and (BigMonster.Size < 3) then Inc(BigMonster.Size);
      Inc(BigMonster.AnimIndex, BigMonster.AnimDir);
      if (BigMonster.AnimIndex = 0) or (BigMonster.AnimIndex = 3) then BigMonster.AnimDir := -BigMonster.AnimDir;
    end;
  end else if BigMonster.Y < 176 then begin
            if BigMonster.XYIndex < 22 then begin
              Inc(BigMonster.XYIndex);
              BigMonster.Y := BigMonster.StartY+KillY[BigMonster.XYIndex];
            end else Inc(BigMonster.Y, 4);
          end;
  if (XPos >= 9*320) and (BigMonster.Y < 135) then begin
    if BigMonster.Size = 0 then PutSprite(MonsterSegm[BigMonster.AnimIndex], BigMonster.X, YPos+BigMonster.Y)
      else if BigMonster.Size < 3 then PutSprite(BigMonsterSegm[3+BigMonster.Size], BigMonster.X, YPos+BigMonster.Y)
        else PutSprite(BigMonsterSegm[BigMonster.AnimIndex], BigMonster.X, YPos+BigMonster.Y);
  end else if BigMonster.Y >= 135 then begin
        Player.Won := True;
        BigMonster.Visible := False;
      end;
end;

procedure LoadFootMonster;
var Size  : array[0..12] of Word;
    Segm  : Word;
    Count : Word;
    f     : file;
begin
  Assign(f, 'FERRIS.SPR'); { Load FOOT.SPR }
  {$I-} Reset(f, 1); {$I+}
  if IOResult <> 0 then MissingFile('FERRIS.SPR');
  Seek(f, FootOffset+8); { "+8": Kennung nicht beachten! }
  BlockRead(f, Count, 2);
  for i := 0 to 12 do BlockRead(f, Size[i], 2);
  Seek(f, Count shl 1+10+FootOffset);
  for i := 0 to 12 do begin
    Segm := MemAlloc(Size[i]);
    BlockRead(f, Mem[Segm:0], Size[i]);
    BigMonsterSegm[i] := Ptr(Segm, 0);
  end;
  Close(f);
end;

procedure DisposeFootMonster;
begin
  for i := 0 to 12 do DisposeSprite(BigMonsterSegm[i]);
end;

procedure InitFootMonster;
begin
  if Setup.AdLibInst then SetFXToChannel(8, 7); { Sound of Monsterfoot to channel 7 }
  BigMonster.Killed := False;
  BigMonster.Loaded := True;
  BigMonster.Visible := False;
  BigMonster.X := 9*320+200; BigMonster.Y := 0;
  BigMonster.OldX := BigMonster.X; BigMonster.OldY := BigMonster.Y;
  BigMonster.StartX := BigMonster.X; BigMonster.StartY := BigMonster.Y;
  BigMonster.AnimIndex := 0; BigMonster.AnimDir := 1;
  BigMonster.AnimDelay := 0;
  BigMonster.XYIndex := 0;
  BigMonster.XSpeed := 0; BigMonster.YSpeed := 0;
  BigMonster.Hits := 0;
  BigMonster.NoMoveDelay := 0;
  BigMonster.Size := 0;
end;

procedure MoveFootMonster;
begin
  BigMonster.OldX := BigMonster.X; BigMonster.OldY := BigMonster.Y;
  if not BigMonster.Killed then begin
    if BigMonster.Visible then BigMonster.AnimDir := -BigMonster.AnimDir;
    if (Random(150) = 0) and (BigMonster.Y = 0) then begin
      BigMonster.XSpeed := 0;
      BigMonster.YSpeed := 8;
    end;
    if XPos >= 9*320 then BigMonster.Visible := True;
    if BigMonster.Visible then
      if (Random(100) = 0) or (BigMonster.X <= XPos+5) or (BigMonster.X >= XPos+200) then
        if BigMonster.XSpeed = 0 then begin
          if Player.X < BigMonster.X then BigMonster.XSpeed := -1
            else BigMonster.XSpeed := 1;
        end else BigMonster.XSpeed := -BigMonster.XSpeed;
    Inc(BigMonster.AnimDelay);
    if ((BigMonster.AnimDelay = 3) and
        (BigMonster.Y < 32) and (BigMonster.YSpeed = 8)) or
       ((BigMonster.AnimDelay = 7) and
        (BigMonster.Y > 0) and (BigMonster.YSpeed = -8)) then begin
      BigMonster.AnimDelay := 0;
      BigMonster.Y := BigMonster.Y+BigMonster.YSpeed;
      if SoundFX and BigMonster.Visible and (BigMonster.Y = 0) then ToneOff(7)
        else if SoundFX and BigMonster.Visible and (BigMonster.Y = 32) then ToneOn(7, 147, 8);
    end else if (BigMonster.AnimDelay = 20) and (BigMonster.Y = 32) then begin
         BigMonster.YSpeed := -8;
         BigMonster.AnimDelay := 0;
       end;
    if BigMonster.Y = 0 then Inc(BigMonster.X, BigMonster.XSpeed);
    if XPos >= 9*320 then begin
      PutSprite(BigMonsterSegm[0], BigMonster.X, YPos+BigMonster.Y);
      if BigMonster.Y = 8 then PutSprite(BigMonsterSegm[1], BigMonster.X+64, YPos)
        else if BigMonster.Y = 16 then PutSprite(BigMonsterSegm[2], BigMonster.X+64, YPos)
          else if BigMonster.Y = 24 then PutSprite(BigMonsterSegm[3], BigMonster.X+64, YPos)
            else if BigMonster.Y = 32 then PutSprite(BigMonsterSegm[4], BigMonster.X+64, YPos)
    end;
  end else begin
        Inc(BigMonster.AnimDelay);
        if BigMonster.AnimDelay > 10 then begin
          BigMonster.AnimDelay := 0;
          if BigMonster.AnimIndex < 12 then Inc(BigMonster.AnimIndex)
            else BigMonster.AnimIndex := 5;
        end;
        Inc(BigMonster.X, BigMonster.XSpeed);
        if (BigMonster.X >= XPos-15) and (BigMonster.X <= XPos+246) then
          PutSprite(BigMonsterSegm[BigMonster.AnimIndex], BigMonster.X, YPos+BigMonster.Y+96)
        else Player.Won := True;
      end;
end;

procedure LoadCarpet;
var Size  : array[0..4] of Word;
    Segm  : Word;
    Count : Word;
    f     : file;
begin
  Assign(f, 'FERRIS.SPR'); { Load CARPET.SPR }
  {$I-} Reset(f, 1); {$I+}
  if IOResult <> 0 then MissingFile('FERRIS.SPR');
  Seek(f, CarpetOffset+8); { "+8": Kennung nicht beachten! }
  BlockRead(f, Count, 2);
  for i := 0 to 4 do BlockRead(f, Size[i], 2);
  Seek(f, Count shl 1+10+CarpetOffset);
  for i := 0 to 4 do begin
    Segm := MemAlloc(Size[i]);
    BlockRead(f, Mem[Segm:0], Size[i]);
    BigMonsterSegm[i] := Ptr(Segm, 0);
  end;
  Close(f);
end;

procedure DisposeCarpet;
begin
  for i := 0 to 4 do DisposeSprite(BigMonsterSegm[i]);
end;

procedure InitCarpet;
begin
  if Setup.AdLibInst then SetFXToChannel(9, 7); { Sound of Carpet to channel 7 }
  BigMonster.Killed := False;
  BigMonster.Loaded := True;
  BigMonster.Visible := False;
  BigMonster.X := 9*320+200; BigMonster.Y := 90;
  BigMonster.OldX := BigMonster.X; BigMonster.OldY := BigMonster.Y;
  BigMonster.StartX := BigMonster.X; BigMonster.StartY := BigMonster.Y;
  BigMonster.AnimIndex := 0; BigMonster.AnimDir := 1;
  BigMonster.AnimDelay := 0;
  BigMonster.XYIndex := 0;
  BigMonster.XSpeed := 0; BigMonster.YSpeed := 1;
  BigMonster.Hits := 0;
  BigMonster.NoMoveDelay := 0;
  BigMonster.Size := 0;
  BigMonster.Shooting := False;
end;

procedure MoveCarpet;
begin
  BigMonster.OldX := BigMonster.X; BigMonster.OldY := BigMonster.Y;
  BigMonster.OldShotX := BigMonster.ShotX; BigMonster.OldShotY := BigMonster.ShotY;
  if not BigMonster.Killed then begin
    if XPos >= 9*320 then BigMonster.Visible := True;
    if BigMonster.Visible then begin
      if BigMonster.XYIndex < 179 then Inc(BigMonster.XYIndex)
        else begin
          BigMonster.XYIndex := 0;
          if SoundFX and BigMonster.Visible then begin
            ToneOff(7);
            ToneOn(7, 147, 10);
          end;
        end;
      BigMonster.Y := (BigMonster.StartY+BeeY[BigMonster.XYIndex]);
      if not BigMonster.Shooting then begin
        BigMonster.ShotX := BigMonster.X+34; BigMonster.ShotY := BigMonster.Y-20;
      end;
      if (Random(30) = 0) and (not BigMonster.Shooting) and (Player.Y > BigMonster.Y+16) then begin
        BigMonster.Shooting := True;
        BigMonster.AnimDelay := 0;
        BigMonster.XSpeed := -((BigMonster.X-Player.X) div (BigMonster.Y-Player.Y));
        BigMonster.YSpeed := 1;
      end;
      if BigMonster.Shooting and (YPos = 25) then begin
        Dec(BigMonster.ShotX, BigMonster.XSpeed); Inc(BigMonster.ShotY, BigMonster.YSpeed);
        if (BigMonster.ShotY > 176) or (BigMonster.ShotX < XPos+16) then BigMonster.Shooting := False;
        Inc(BigMonster.AnimDelay);
        if BigMonster.AnimDelay = 6 then begin
          Inc(BigMonster.AnimIndex);
          if BigMonster.AnimIndex = 3 then BigMonster.AnimIndex := 0
            else BigMonster.AnimDelay := 0;
        end;
      end;
      if XPos >= 9*320 then begin
        PutSprite(BigMonsterSegm[4], BigMonster.X, YPos+BigMonster.Y);
        PutSprite(BigMonsterSegm[BigMonster.AnimIndex], BigMonster.X+28, YPos+BigMonster.Y-12);
        PutSprite(BigMonsterSegm[3], BigMonster.ShotX, YPos+BigMonster.ShotY);
        if BigMonster.ShotY > 130 then PutSprite(BigMonsterSegm[3], BigMonster.X+34, YPos+BigMonster.Y-20);
      end;
    end;
  end else if BigMonster.Y < 176 then begin
             Inc(BigMonster.Y, 2);
             PutSprite(BigMonsterSegm[2], BigMonster.X+28, YPos+BigMonster.Y);
           end else begin
                 BigMonster.Visible := False;
                 Player.Won := True;
               end;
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
  StandardVideoMode($03);
  GetSetup;
  InitKeyboard;
  if Setup.JoyInst then SetupJoystick;
  Initialize;
  repeat
    Player.Killed := False;
    Player.Score := 0;
    Player.Lives := 5;
    LevelNum := 0;
    Randomize;
    LevelMusic := 8;
    Quit := False;
    MainMenu;
    repeat
      Player.LevelScore := Player.Score;
      Player.LevelLives := Player.Lives;
      LoadLevel(LevelNum);
      if (LevelNum = BigMonsterLevel[0]) and (not BigMonster.Loaded) then LoadBeeMonster;
      if LevelNum = BigMonsterLevel[0] then InitBeeMonster;
      if (LevelNum = BigMonsterLevel[1]) and (not BigMonster.Loaded) then LoadFootMonster;
      if LevelNum = BigMonsterLevel[1] then InitFootMonster;
      if (LevelNum = BigMonsterLevel[2]) and (not BigMonster.Loaded) then LoadCarpet;
      if LevelNum = BigMonsterLevel[2] then InitCarpet;
      DrawMap;
      ShowTime;
      ShowScore;
      MoveModeOff;
      ShowLives;
      ShowLevelNum;
      FadeIn(ActPal);
      ShowInfos(1);
      MoveModeOn;
      if Music then PlayMOD;
      repeat
        asm
           cmp       AnimBkgrDelay, 12    { if AnimBkgrDelay = 12 then AnimBackgrounds(AnimBkgrInc); }
           jne       @@1
           push      AnimBkgrInc
           call      AnimBackgrounds
          @@1:
           push      AnimBkgrInc         { CrumbleWalls(AnimBkgrInc);          }
           call      CrumbleWalls
           push      AnimBkgrInc         { SteamOut(AnimBkgrInc);              }
           call      SteamOut
           cmp       BridgeMeltDelay, 6  { if BridgeMeltDelay = 6 then begin   }
           jne       @@2                 {   BridgeMeltDelay := 0;             }
           mov       BridgeMeltDelay, 0  {   MeltBridges(BridgeMelt)           }
           push      BridgeMelt          { end else MeltBridges(NoBridgeMelt); }
           call      MeltBridges
          @@2:
           push      NoBridgeMelt
           call      MeltBridges
        end;
        MoveModeOff;
        if Player.TimeDelay = 0 then begin
          if (LevelNum = BigMonsterLevel[0]) and BigMonster.Visible and
             (BigMonster.NoMoveDelay < 255) then Inc(BigMonster.NoMoveDelay);
          Dec(Player.InvulnerableCount);
          if Player.InvulnerableCount = 0 then begin
            Player.InvulnerableCount := 20;
            Player.Invulnerable := False;
          end;
          if Player.Time > 0 then begin
            Player.TimeDelay := 100;
            Dec(Player.Time);
            ShowTime;
          end else begin
            if SoundFX then begin
              ToneOff(5); ToneOn(5, 35, 12);
            end;
            Player.Killed := True;
            Player.StartY := Player.Y;
            Player.XYIndex := 0;
          end;
        end;
        if Player.Invulnerable and (not Player.Killed) then begin
          ShowInvulnerableCount;
          PutSprite(Player.Segm[Player.ActAnim+Player.AnimIndex+24], Player.X, Player.Y+YPos)
        end else PutSprite(Player.Segm[Player.ActAnim+Player.AnimIndex], Player.X, Player.Y+YPos);
        if InternalFX then begin
          Inc(SoundCount);
          if SoundCount > 9 then begin
            InternalFX := False;
            SoundCount := 0; SoundIndex := 0;
            NoSound;
          end else begin
            Inc(SoundIndex);
            Sound(InternalEffect[InternalFXNum, SoundIndex]);
          end;
        end;
        MoveMines;
        MoveBees;
        MoveMushrooms;
        MoveCrawlers;
        MoveBalls;
        MoveSlimes;
        MoveAliens;
        MoveWorms;
        MoveFishes;
        MoveHelis;
        MoveSweeties;
        MoveJumpSlimes;
        MoveDrops;
        MoveShots;
        MovePlayerShot;
        if LevelNum = BigMonsterLevel[0] then MoveBeeMonster
          else if LevelNum = BigMonsterLevel[1] then MoveFootMonster
            else if LevelNum = BigMonsterLevel[2] then MoveCarpet;
        if Music then MTPoll;
        Scroll;
        if not Player.Killed then begin
          CheckKeyboardInput;
          CheckCollect;
        end else if Player.Y < 176 then begin
          Player.Invulnerable := True;
          Player.OldY := Player.Y;
          if Player.XYIndex < 22 then begin
            Inc(Player.XYIndex);
            Player.Y := Player.StartY+KillY[Player.XYIndex];
            if Player.Y < 0 then Player.Y := 0;
          end else Inc(Player.Y, 4);
        end;
        if Player.Shooting then begin
          CrashResult := GetCrash(1);
          if CrashResult <> $FFFF then begin
            CheckSpriteJumpHit;
            CheckSpriteShotHit;
          end;
          if (LevelNum = BigMonsterLevel[0]) and BigMonster.Visible then begin
            if Player.Shooting and TestCrash(1, BigMonster.X+20, 24, BigMonster.Y+5, 41) then begin
              Player.Shooting := False;
              if BigMonster.Size = 0 then BigMonster.Size := 1;
              if SoundFX then begin
                ToneOff(5); ToneOn(5, 35, 12);
              end;
              Inc(BigMonster.Hits);
              if BigMonster.Hits = 10 then begin
                BigMonster.Killed := True;
                BigMonster.StartY := BigMonster.Y;
                BigMonster.XYIndex := 0;
              end;
            end;
          end else if (LevelNum = BigMonsterLevel[1]) and BigMonster.Visible then begin
                if Player.Shooting and TestCrash(1, BigMonster.X+10, 60, BigMonster.Y+96, 30) then begin
                  Player.Shooting := False;
                  if SoundFX then begin
                    ToneOff(5); ToneOn(5, 35, 12);
                  end;
                  Inc(BigMonster.Hits);
                  if BigMonster.Hits = 15 then begin
                    BigMonster.Visible := False;
                    BigMonster.Killed := True;
                    BigMonster.AnimIndex := 5;
                    if BigMonster.X < 160 then BigMonster.XSpeed := 1
                      else BigMonster.XSpeed := -1;
                  end;
                end;
              end else if (LevelNum = BigMonsterLevel[2]) and BigMonster.Visible then begin
                if Player.Shooting and TestCrash(1, BigMonster.X+28, 16, BigMonster.Y-12, 22) then begin
                  Player.Shooting := False;
                  if SoundFX then begin
                    ToneOff(5); ToneOn(5, 35, 12);
                  end;
                  Inc(BigMonster.Hits);
                  if BigMonster.Hits = 15 then begin
                    BigMonster.Visible := False;
                    BigMonster.Killed := True;
                    BigMonster.AnimIndex := 2;
                  end;
                end;
              end
        end;
        if not Player.Invulnerable then begin
          CrashResult := GetCrash(0);
          if (CrashResult >= 2) and (CrashResult <> $FFFF) then begin
            Player.Killed := True;
            Player.StartY := Player.Y;
            Player.XYIndex := 0;
            if Player.Falling then CheckSpriteJumpHit;
            if Player.Killed then
              if SoundFX then begin
                ToneOff(5); ToneOn(5, 35, 12);
              end;
          end;
          if (LevelNum = BigMonsterLevel[0]) and BigMonster.Visible then begin
            if TestCrash(0, BigMonster.X+20, 24, BigMonster.Y+5, 41) then begin
              if SoundFX then begin
                ToneOff(5); ToneOn(5, 35, 12);
              end;
              Player.Killed := True;
              Player.StartY := Player.Y;
              Player.XYIndex := 0;
            end;
          end else if (LevelNum = BigMonsterLevel[1]) and BigMonster.Visible and (BigMonster.Y <> 0) then begin
                if TestCrash(0, BigMonster.X+10, 60, BigMonster.Y+100, 28) then begin
                  if SoundFX then begin
                    ToneOff(5); ToneOn(5, 35, 12);
                  end;
                  Player.Killed := True;
                  Player.StartY := Player.Y;
                  Player.XYIndex := 0;
                end;
              end else if (LevelNum = BigMonsterLevel[2]) and BigMonster.Visible and (BigMonster.Y <> 0) then begin
                if TestCrash(0, BigMonster.ShotX, 10, BigMonster.ShotY, 10) then begin
                  if SoundFX then begin
                    ToneOff(5); ToneOn(5, 35, 12);
                  end;
                  Player.Killed := True;
                  Player.StartY := Player.Y;
                  Player.XYIndex := 0;
                end;
              end;
        end;
        asm
             cmp        Player.Helicopter, 1      { if (not Player.Helicopter) then Inc(Player.BoringCounter); }
             je         @@1                       { if Player.BoringCounter = 200 then Player.ActAnim := 12    }
             inc        Player.BoringCounter      {   else if Player.BoringCounter > 200 then IncPlayerAnimIndex;}
             cmp        Player.BoringCounter, 200
             jb         @@1
             je         @@2
             call       IncPlayerAnimIndex
             jmp        @@1
          @@2:
             mov        Player.ActAnim, 12
          @@1:
        end;
        if Player.Jumping then begin
          Inc(Player.JumpIndex);
          Player.Y := Player.JumpStartY-Player.JumpSinus[Player.JumpIndex];
          if ((Player.JumpIndex = 15) and (not MayJump)) or
             ((Player.JumpIndex = 31) and (not MayJump)) or
             (Player.JumpIndex = 50) or (Player.Y <= 0) then begin
            Player.FallDelay := 2;
            Player.JumpIndex := 0;
            Player.Jumping := False;
          end;
        end;
        asm
           mov       al, Player.FallDelay  { if Player.FallDelay > 0 then Dec(Player.FallDelay); }
           and       al, al
           jz        @@1
           dec       al
           mov       Player.FallDelay, al
          @@1:
           cmp       Player.Helicopter, 1  { if (not Player.Helicopter) and FallDown and (Player.FallDelay = 0) then }
           je        @@2
           call      FallDown
           and       ax, ax
           jz        @@2
           cmp       Player.Falldelay, 0
           jnz       @@2
           inc       Player.Y
           cmp       Player.Y, 176
           jbe       @@2
           mov       Player.Killed, 1
          @@2:
           inc       AnimBkgrDelay
           inc       BridgeMeltDelay
           inc       Player.TimeDelay
        end;
      until (Player.Y >= 176) or Player.Won;
      NoSound;
      if Player.Y >= 176 then Player.Killed := True;
      if SoundFX then begin
        ToneOff(4);
        ToneOff(7);
        ToneOff(8);
      end;
      if Music then StopMod;
      if Player.Killed then begin
        if Player.Time = 0 then ShowInfos(3);
        Player.Lives := Player.LevelLives;
        Dec(Player.Lives);
        if Player.Lives <> 255 then Player.Score := Player.LevelScore;
        if (Player.Lives = 255) and not Quit then begin
          ShowInfos(2);
          Quit := True;
          EnterHiScore;
        end;
      end;
      if Player.Won then begin
        if Setup.SBInst then begin
          i := Random(6)+1;
          if i = LevelMusic then
            if i < 6 then Inc(i) else i := 1;
          LevelMusic := i;
          FreeMOD;
          UninitMT;
          InitMT(Setup.SBIOAddr, Setup.SBIRQ, Setup.DMACh, 0, Setup.Samplerate);
          if LevelNum <> 26 then LoadMOD(MODNames[LevelMusic]+#0)
            else LoadMOD('FERRIS_7.MUS'+#0);
        end;
        while Player.Time > 0 do begin
          Dec(Player.Time);
          Player.Score := Player.Score+100;
          if SoundFX and (not Setup.AdLibInst) then begin
            Sound(900); Delay(2);
            NoSound;
          end else if SoundFX then begin
            ToneOff(0); ToneOn(0, 174, 10);
          end;
          MoveModeOff;
          WaitVRetrace;
          ShowTime;
          ShowScore;
        end;
        St := '         ';
        for i := 1 to Length(Passwords[LevelNum+1]) do St[i] := Chr(155+i-Ord(Passwords[LevelNum+1, i]));
        Mem[Seg(St):Ofs(St)] := Length(Passwords[LevelNum+1]);
        MoveModeOff;
        Stripe(XPos+66, 200-YPos+138, 194, 21, 0);
        WriteNText(XPos+68, 200-YPos+140, 15, 255, 'Password for next level:');
        WriteNText(XPos+160-(Length(St) shl 2), 200-YPos+150, 15, 255, St);
        Delay(2000);
        repeat if UseJoy then GetJoystick; until (Port[$60] < $80) or (JoyButton1 and UseJoy) or (JoyButton2 and UseJoy);
        if LevelNum = BigMonsterLevel[0] then begin
          DisposeBeeMonster;
          BigMonster.Loaded := False;
        end else if LevelNum = BigMonsterLevel[1] then begin
          DisposeFootMonster;
          BigMonster.Loaded := False;
        end else if LevelNum = BigMonsterLevel[2] then begin
          DisposeCarpet;
          BigMonster.Loaded := False;
        end;
        Inc(LevelNum);
        if LevelNum = 27 then begin
          FadeOut;
          EndingSequence;
          Quit := True;
        end;
      end;
      FadeOut;
      Reinitialize;
    until Quit;
    if Setup.SBInst then begin
      StopMod;
      FreeMOD;
      UninitMT;
      InitMT(Setup.SBIOAddr, Setup.SBIRQ, Setup.DMACh, 0, Setup.Samplerate);
    end;
  until 1 = 2;
end.
