// ****************************************************************************************************************
//
//  TileDrop - A simple falling-block game
//
//  Original Pascal Tetris Copyright (c) 2026 Mike Dailly
//  Adapted and optimized for PASTA/84 (IR4th)
//
//  MIT License
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in all
//  copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
//  SOFTWARE.
//
// ****************************************************************************************************************
program TileDrop;

{$m 1024}

{$I graph.pas}
{$I joystick.pas}

type
  eState = (State_InitFrontEnd, State_FrontEnd, State_QuitFrontEnd,
            State_InitGame, State_Game, State_QuitGame);
  tBLOCK_ARRAY = array[0..15] of byte;

const
  MAPY = 20;
  MAPX = 11;
  MAX_BLOCKS = 6;     // 0 to 6

  gBlocks : array[0..111] of byte = (
    0,0,0,0, 0,3,3,0, 0,3,3,0, 0,0,0,0,
    0,2,0,0, 0,2,2,0, 0,2,0,0, 0,0,0,0,
    0,0,4,0, 0,0,4,0, 0,4,4,0, 0,0,0,0,
    0,5,0,0, 0,5,0,0, 0,5,0,0, 0,5,0,0,
    0,6,0,0, 0,6,0,0, 0,6,6,0, 0,0,0,0,
    0,0,0,0, 0,7,7,0, 7,7,0,0, 0,0,0,0,
    0,0,0,0, 7,7,0,0, 0,7,7,0, 0,0,0,0
  );

var
  // Display & timing state
  gTileColors : array[0..8] of Integer;
  gTextColor  : Integer;
  gCharW      : Integer;
  gTileW      : Integer;
  gTileH      : Integer;
  gTextStepX  : Integer;
  gScreenW    : Integer;
  gScreenH    : Integer;
  gOriginX    : Integer;
  gOriginY    : Integer;
  gHasVSync   : Boolean;

  // Input state
  gKeyLeft     : Boolean;
  gKeyRight    : Boolean;
  gKeyDown     : Boolean;
  gKeyRotate   : Boolean;
  gKeyStart    : Boolean;
  gKeyIncLevel : Boolean;
  gKeyDecLevel : Boolean;
  gPrevJoy     : Integer;

  // Game state
  gStartLevel            : byte;
  gGameState             : eState;
  gCompleteLines         : array[0..MAPY] of byte;
  gMap                   : array[0..MAPY, 0..MAPX] of byte;
  gBlock                 : tBLOCK_ARRAY;
  gRotBlock              : tBLOCK_ARRAY;
  gStartDelay            : Integer;
  gBlockSelect           : Byte;
  gBlockX                : byte;
  gBlockY                : byte;
  gBlockDropSpeed        : byte;
  gBlockDropSpeed_Master : byte;
  gScore                 : Integer;
  gLines                 : Integer;
  gLevel                 : byte;


// *********************************************************************************************************
// Display, timing, and input helpers
// *********************************************************************************************************
procedure SetState(state : eState);
begin
  gGameState := state;
end;

procedure SetOrigin(pixelW, rows, stepX : Integer);
begin
  gTextStepX := stepX;
  gOriginX := ((gScreenW - pixelW) div (2 * gCharW)) * gCharW;
  gOriginY := ((gScreenH - rows * gTileH) div (2 * gTileH)) * gTileH;
  if gOriginX < 0 then gOriginX := 0;
  if gOriginY < 0 then gOriginY := 0;
end;

procedure CreateTiles;
begin
  OpenGraph(256, 192, 256);
  gScreenW := GetMaxX + 1;
  gScreenH := GetMaxY + 1;
  gCharW := TextWidth('A');
  gTileH := TextHeight('A');
  if gCharW < 1 then gCharW := 1;
  if gTileH < 1 then gTileH := 1;
  gTileW := gCharW;
  if (gTileW = 1) and (gTileH <= 2) then
    gTileW := 2;
  gHasVSync := GetRefreshRate > 0;
  gPrevJoy := 0;

  // Match original tiles.pal RGB333 colors
  gTileColors[0] := RGBToColor(0, 0, 0);
  gTileColors[1] := RGBToColor(255, 0, 255);
  gTileColors[2] := RGBToColor(255, 255, 0);
  gTileColors[3] := RGBToColor(109, 255, 255);
  gTileColors[4] := RGBToColor(255, 36, 36);
  gTileColors[5] := RGBToColor(0, 255, 0);
  gTileColors[6] := RGBToColor(255, 145, 109);
  gTileColors[7] := RGBToColor(255, 182, 182);
  gTileColors[8] := RGBToColor(145, 109, 182);
  gTextColor := RGBToColor(255, 218, 0);
  Border(gTileColors[0]);
end;

procedure CLS;
begin
  TextBackground(gTileColors[0]);
  ClrScr;
end;

procedure WaitVBlank;
begin
  if gHasVSync then
    WaitVSync
  else
    Delay(20);
end;

procedure DrawTile(x, y, tile : byte);
var
  px, py : Integer;
begin
  px := gOriginX + Integer(x) * gTileW;
  py := gOriginY + Integer(y) * gTileH;
  if (px < 0) or (py < 0) or (px + gTileW > gScreenW) or (py + gTileH > gScreenH) then
    Exit;
  SetFillStyle(SolidFill, gTileColors[tile]);
  Bar(px, py, px + gTileW - 1, py + gTileH - 1);
end;

procedure Print(x, y : byte; const txt : string; clearBg : Boolean);
var
  px, py, w : Integer;
begin
  w := Length(txt) * gCharW;
  if w <= 0 then Exit;
  px := gOriginX + Integer(x) * gTextStepX;
  py := gOriginY + Integer(y) * gTileH;
  if clearBg then
  begin
    SetFillStyle(SolidFill, gTileColors[0]);
    Bar(px, py, px + w - 1, py + gTileH - 1);
  end;
  SetColor(gTextColor);
  OutTextXY(px, py, txt);
end;

procedure PrintNum(x, y, width : byte; n : Integer);
var
  s       : string;
  px, py  : Integer;
  pad     : Integer;
begin
  Str(n, s);
  px := gOriginX + Integer(x) * gTextStepX;
  py := gOriginY + Integer(y) * gTileH;
  SetFillStyle(SolidFill, gTileColors[0]);
  Bar(px, py, px + Integer(width) * gCharW - 1, py + gTileH - 1);
  pad := Integer(width) - Length(s);
  if pad < 0 then pad := 0;
  SetColor(gTextColor);
  OutTextXY(px + pad * gCharW, py, s);
end;

procedure ReadInput;
var
  ch       : Char;
  ext      : Byte;
  joy, trg : Integer;
begin
  gKeyLeft := False;
  gKeyRight := False;
  gKeyDown := False;
  gKeyRotate := False;
  gKeyStart := False;
  gKeyIncLevel := False;
  gKeyDecLevel := False;

  if JoyCount > 0 then
  begin
    joy := JoyState(0);
    trg := joy and not gPrevJoy;
    gPrevJoy := joy;
    if (trg and JoyLeft) <> 0 then gKeyLeft := True;
    if (trg and JoyRight) <> 0 then gKeyRight := True;
    if (trg and JoyDown) <> 0 then gKeyDown := True;
    if (trg and (JoyUp or JoyFire)) <> 0 then gKeyRotate := True;
    if (trg and (JoyFire or JoyStart)) <> 0 then gKeyStart := True;
    if (trg and JoyUp) <> 0 then gKeyIncLevel := True;
    if (trg and JoyDown) <> 0 then gKeyDecLevel := True;
  end;

  if KeyPressed then
  begin
    ch := ReadKey;
    if ch = #0 then
    begin
      if KeyPressed then
        ext := Ord(ReadKey)
      else
        ext := 0;
      case ext of
        $4B: gKeyLeft := True;
        $4D: gKeyRight := True;
        $50: begin gKeyDown := True; gKeyDecLevel := True; end;
        $48: begin gKeyRotate := True; gKeyIncLevel := True; end;
      end;
    end
    else
    begin
      ch := UpCase(ch);
      case ch of
        #27, 'Q':
          begin
            CloseGraph;
            Halt;
          end;
        '1', #13: gKeyStart := True;
        '2': gKeyIncLevel := True;
        '3': gKeyDecLevel := True;
        'Z', 'O', '5': gKeyLeft := True;
        'X', 'P', '8': gKeyRight := True;
        'A', '6': gKeyDown := True;
        ' ', 'W': gKeyRotate := True;
      end;
    end;
  end;
end;


// *********************************************************************************************************
// Front End
// *********************************************************************************************************
procedure DrawStartLevel;
begin
  PrintNum(12, 13, 2, gStartLevel);
end;

procedure DrawMenu;
begin
  Print(0, 0, '1  -  START GAME', False);
  Print(0, 2, '2  -  INCREASE START LEVEL', False);
  Print(0, 4, '3  -  DECREASE START LEVEL', False);
  Print(7, 11, 'START LEVEL', False);
  DrawStartLevel;
  Print(1, 18, 'TILEDROP BY MIKE DAILLY', False);
end;

procedure FE_Init;
begin
  CLS;
  SetOrigin(26 * gCharW, 19, gCharW);
  DrawMenu;
  SetState(State_FrontEnd);
end;

procedure FE_Process;
begin
  if gKeyStart then
    SetState(State_QuitFrontEnd)
  else if gKeyIncLevel then
  begin
    if gStartLevel < 20 then
    begin
      Inc(gStartLevel);
      DrawStartLevel;
    end;
  end
  else if gKeyDecLevel then
  begin
    if gStartLevel > 0 then
    begin
      Dec(gStartLevel);
      DrawStartLevel;
    end;
  end;
end;

procedure FE_Quit;
begin
  SetState(State_InitGame);
end;


// *********************************************************************************************************
// Game Processing
// *********************************************************************************************************
procedure UpdateDropSpeed;
var
  spd : Integer;
begin
  spd := 30 - Integer(gLevel) * 2;
  if spd < 4 then spd := 4;
  gBlockDropSpeed_Master := spd;
end;

procedure PrintPanel;
begin
  PrintNum(14, 3, 5, gScore);
  PrintNum(14, 9, 5, gLevel);
  PrintNum(14, 14, 5, gLines);
end;

procedure PickBlock;
var
  index, b : Byte;
begin
  gBlockSelect := Random(MAX_BLOCKS + 1);
  index := gBlockSelect * 16;
  for b := 0 to 15 do
    gBlock[b] := gBlocks[index + b];
  gBlockX := 4;
  gBlockY := 0;
end;

procedure DrawPlayArea;
var
  x, y, c : byte;
begin
  FillChar(gMap, SizeOf(gMap), 0);

  c := 3;
  for y := 0 to MAPY - 1 do
  begin
    gMap[y, 0] := c;
    gMap[y, MAPX] := c;
    DrawTile(0, y, c);
    DrawTile(MAPX, y, c);
  end;

  for x := 0 to MAPX do
  begin
    gMap[MAPY, x] := c;
    DrawTile(x, MAPY, c);
  end;
end;

procedure SetupScreen;
begin
  CLS;
  SetOrigin(14 * gTileW + 5 * gCharW, 21, gTileW);
  DrawPlayArea;
  Print(14, 2, 'SCORE', False);
  Print(14, 8, 'LEVEL', False);
  Print(14, 13, 'LINES', False);
  PrintPanel;
end;

function IsEmpty(X, Y : Byte; var Block : tBLOCK_ARRAY) : Boolean;
var
  r, c, idx, cx : Byte;
begin
  idx := 0;
  for r := 0 to 3 do
  begin
    for c := 0 to 3 do
    begin
      if Block[idx] > 0 then
      begin
        cx := X + c;
        if cx < 240 then
          if gMap[Y + r, cx] <> 0 then
          begin
            IsEmpty := False;
            Exit;
          end;
      end;
      Inc(idx);
    end;
  end;
  IsEmpty := True;
end;

procedure DrawInToMap(X, Y : Byte);
var
  r, c, idx : Byte;
begin
  idx := 0;
  for r := 0 to 3 do
  begin
    for c := 0 to 3 do
    begin
      if gBlock[idx] > 0 then
        gMap[Y + r, X + c] := gBlock[idx];
      Inc(idx);
    end;
  end;
end;

procedure DrawBlock(X, Y : Byte; Clear : Boolean);
var
  r, c, idx, tile : Byte;
begin
  idx := 0;
  for r := 0 to 3 do
  begin
    for c := 0 to 3 do
    begin
      tile := gBlock[idx];
      if tile > 0 then
      begin
        if Clear then tile := 0;
        DrawTile(X + c, Y + r, tile);
      end;
      Inc(idx);
    end;
  end;
end;

procedure RotateBlock;
var
  r, c, i : byte;
begin
  for r := 0 to 3 do
    for c := 0 to 3 do
      gRotBlock[r * 4 + c] := gBlock[(3 - c) * 4 + r];

  if IsEmpty(gBlockX, gBlockY, gRotBlock) then
    for i := 0 to 15 do
      gBlock[i] := gRotBlock[i];
end;

procedure CompressMap;
var
  x, dst, src : Integer;
  v           : byte;
begin
  dst := MAPY - 1;
  for src := MAPY - 1 downto 0 do
  begin
    if gCompleteLines[src] = 0 then
    begin
      if dst <> src then
        for x := 1 to MAPX - 1 do
        begin
          v := gMap[src, x];
          if gMap[dst, x] <> v then
          begin
            gMap[dst, x] := v;
            DrawTile(x, dst, v);
          end;
        end;
      Dec(dst);
    end;
  end;

  while dst >= 0 do
  begin
    for x := 1 to MAPX - 1 do
      if gMap[dst, x] <> 0 then
      begin
        gMap[dst, x] := 0;
        DrawTile(x, dst, 0);
      end;
    Dec(dst);
  end;
end;

procedure DetectFullLines;
var
  i, x, y, count : byte;
  newLevel       : Integer;
begin
  count := MAPY;
  for y := 0 to MAPY - 1 do
  begin
    gCompleteLines[y] := 1;
    for x := 1 to MAPX - 1 do
    begin
      if gMap[y, x] = 0 then
      begin
        gCompleteLines[y] := 0;
        Dec(count);
        Break;
      end;
    end;
  end;

  if count = 0 then Exit;
  Inc(gLines, count);

  case count of
    1: Inc(gScore, 40);
    2: Inc(gScore, 100);
    3: Inc(gScore, 300);
    4: Inc(gScore, 1200);
  end;

  newLevel := Integer(gStartLevel) + (gLines div 10);
  if newLevel > 20 then newLevel := 20;
  if newLevel > gLevel then
  begin
    gLevel := newLevel;
    UpdateDropSpeed;
  end;

  // Flash completed lines 5 times
  for i := 0 to 4 do
  begin
    for y := 0 to MAPY - 1 do
      if gCompleteLines[y] = 1 then
        for x := 1 to MAPX - 1 do
          DrawTile(x, y, 6);
    Delay(200);

    for y := 0 to MAPY - 1 do
      if gCompleteLines[y] = 1 then
        for x := 1 to MAPX - 1 do
        begin
          gMap[y, x] := 0;
          DrawTile(x, y, 0);
        end;
    Delay(200);
  end;

  CompressMap;
  PrintPanel;
end;

procedure ProcessBlock;
var
  hit : Boolean;
begin
  if gStartDelay > 0 then
  begin
    Dec(gStartDelay);
    Exit;
  end;

  if gBlockSelect = 255 then
  begin
    PickBlock;
    hit := IsEmpty(gBlockX, gBlockY, gBlock);
    gBlockDropSpeed := gBlockDropSpeed_Master;
    DrawBlock(gBlockX, gBlockY, False);
    if not hit then
      SetState(State_QuitGame);
    Exit;
  end;

  if gBlockDropSpeed > 0 then
    Dec(gBlockDropSpeed)
  else
  begin
    gBlockDropSpeed := gBlockDropSpeed_Master;
    if IsEmpty(gBlockX, gBlockY + 1, gBlock) then
    begin
      DrawBlock(gBlockX, gBlockY, True);
      Inc(gBlockY);
      DrawBlock(gBlockX, gBlockY, False);
    end
    else
    begin
      DrawInToMap(gBlockX, gBlockY);
      gStartDelay := 30;
      gBlockSelect := 255;
      DetectFullLines;
      Exit;
    end;
  end;

  if gKeyLeft then
  begin
    if IsEmpty(gBlockX - 1, gBlockY, gBlock) then
    begin
      DrawBlock(gBlockX, gBlockY, True);
      Dec(gBlockX);
      DrawBlock(gBlockX, gBlockY, False);
    end;
  end
  else if gKeyRight then
  begin
    if IsEmpty(gBlockX + 1, gBlockY, gBlock) then
    begin
      DrawBlock(gBlockX, gBlockY, True);
      Inc(gBlockX);
      DrawBlock(gBlockX, gBlockY, False);
    end;
  end
  else if gKeyDown then
    gBlockDropSpeed := 0
  else if gKeyRotate then
  begin
    DrawBlock(gBlockX, gBlockY, True);
    RotateBlock;
    DrawBlock(gBlockX, gBlockY, False);
  end;
end;

procedure Game_Init;
begin
  gBlockSelect := 255;
  gStartDelay := 30;
  gScore := 0;
  gLines := 0;
  gLevel := gStartLevel;
  UpdateDropSpeed;
  SetupScreen;
  SetState(State_Game);
end;

procedure Game_Process;
begin
  ProcessBlock;
end;

procedure Game_Quit;
var
  px, py : Integer;
begin
  px := gOriginX + gTileW + (10 * gTileW - 10 * gCharW) div 2;
  py := gOriginY + 10 * gTileH;
  SetFillStyle(SolidFill, gTileColors[0]);
  Bar(px, py, px + 10 * gCharW - 1, py + gTileH - 1);
  SetColor(gTextColor);
  OutTextXY(px, py, 'GAME  OVER');
  Delay(3000);
  SetState(State_InitFrontEnd);
end;


// *********************************************************************************************************
// Main Start up
// *********************************************************************************************************
begin
  CreateTiles;
  Randomize;
  SetState(State_InitFrontEnd);

  while True do
  begin
    WaitVBlank;
    ReadInput;
    case gGameState of
      State_InitFrontEnd: FE_Init;
      State_FrontEnd:     FE_Process;
      State_QuitFrontEnd: FE_Quit;
      State_InitGame:     Game_Init;
      State_Game:         Game_Process;
      State_QuitGame:     Game_Quit;
    else
      SetState(State_InitFrontEnd);
    end;
  end;
end.
