// ****************************************************************************************************************
//
// Kernal.pas - PASTA/84 (IR4th) hardware/RTL layer
//
// ****************************************************************************************************************

var
  gTileColors : array[0..8] of Integer;
  gTextColor  : Integer;
  gTileW      : Integer;
  gTileH      : Integer;
  gOriginX    : Integer;
  gOriginY    : Integer;
  gHasVSync   : Boolean;
  gHadKey     : Boolean;

procedure SetCpuSpeed(speed : byte);
begin
end;

procedure SetNextReg(reg, val : byte);
begin
  if reg = $2f then
  begin
    if val = 0 then
    begin
      // Centre front-end menu (cols 5..32 = 28 cols, rows 7..25 = 19 rows)
      gOriginX := (((GetMaxX + 1) - 28 * gTileW) div (2 * gTileW) - 5) * gTileW;
      gOriginY := (((GetMaxY + 1) - 19 * gTileH) div (2 * gTileH) - 7) * gTileH;
    end
    else
    begin
      // Centre game play area + panel (cols 0..19 = 20 cols, rows 0..20 = 21 rows)
      gOriginX := (((GetMaxX + 1) - 20 * gTileW) div (2 * gTileW)) * gTileW;
      gOriginY := (((GetMaxY + 1) - 21 * gTileH) div (2 * gTileH)) * gTileH;
    end;
  end;
end;

procedure SetUpIRQs;
begin
  gHasVSync := not (HasSystemTarget(SystemTargetArm64) or
                    HasSystemTarget(SystemTargetCpm) or
                    HasSystemTarget(SystemTargetRv32) or
                    HasSystemTarget(SystemTargetVirt) or
                    HasSystemTarget(SystemTargetBc));
  gHadKey := false;
end;

procedure WaitVBlank;
begin
  if gHasVSync then
    WaitVSync
  else
    Delay(20);
end;

procedure ReadKeyboard;
var
  ch  : Char;
  ext : Byte;
  joy : Integer;
begin
  FillChar(gKeys, SizeOf(gKeys), 0);

  if JoyCount > 0 then
  begin
    joy := JoyState(0);
    if (joy and JoyLeft) <> 0 then gKeys[VK_5] := $FF;
    if (joy and JoyRight) <> 0 then gKeys[VK_8] := $FF;
    if (joy and JoyDown) <> 0 then gKeys[VK_6] := $FF;
    if (joy and (JoyUp or JoyFire)) <> 0 then gKeys[VK_SPACE] := $FF;
    if (joy and (JoyFire or JoyStart)) <> 0 then gKeys[VK_1] := $FF;
  end;

  if gHadKey then
  begin
    gHadKey := false;
    Exit;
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
        $4B: gKeys[VK_5] := $FF;     // Left arrow
        $4D: gKeys[VK_8] := $FF;     // Right arrow
        $50: gKeys[VK_6] := $FF;     // Down arrow
        $48: gKeys[VK_SPACE] := $FF; // Up arrow -> rotate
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
        '1': gKeys[VK_1] := $FF;
        '2': gKeys[VK_2] := $FF;
        '3': gKeys[VK_3] := $FF;
        '5': gKeys[VK_5] := $FF;
        '6': gKeys[VK_6] := $FF;
        '8': gKeys[VK_8] := $FF;
        'A': gKeys[VK_A] := $FF;
        'D': gKeys[VK_D] := $FF;
        'O': gKeys[VK_O] := $FF;
        'P': gKeys[VK_P] := $FF;
        'S': gKeys[VK_S] := $FF;
        'W': gKeys[VK_SPACE] := $FF;
        'X': gKeys[VK_X] := $FF;
        'Z': gKeys[VK_Z] := $FF;
        ' ': gKeys[VK_SPACE] := $FF;
        #13: gKeys[VK_ENTER] := $FF;
      end;
    end;
    gHadKey := true;
  end;
end;

procedure DebugPrint(src : string);
begin
end;

procedure DrawTile(x, y, tile, oldTile : byte);
var
  px, py : Integer;
  ch : Char;
  s : String;
begin
  px := gOriginX + Integer(x) * gTileW;
  py := gOriginY + Integer(y) * gTileH;
  if (px < 0) or (py < 0) or (px + gTileW > GetMaxX + 1) or (py + gTileH > GetMaxY + 1) then
    Exit;

  if tile <= 8 then
  begin
    SetFillStyle(SolidFill, gTileColors[tile]);
    Bar(px, py, px + gTileW - 1, py + gTileH - 1);
  end
  else
  begin
    if (tile >= 9) and (tile <= 18) then
      ch := Chr(Ord('0') + (tile - 9))
    else if (tile >= 19) and (tile <= 44) then
      ch := Chr(Ord('A') + (tile - 19))
    else if tile = 45 then
      ch := '-'
    else
      ch := ' ';

    if oldTile <> 0 then
    begin
      SetFillStyle(SolidFill, gTileColors[0]);
      Bar(px, py, px + gTileW - 1, py + gTileH - 1);
    end;
    SetColor(gTextColor);
    s := ' ';
    s[1] := ch;
    OutTextXY(px, py, s);
  end;
end;

procedure SetTile(x, y, tile : byte);
var
  oldTile : byte;
begin
  oldTile := gScreen[y, x];
  if oldTile <> tile then
  begin
    gScreen[y, x] := tile;
    DrawTile(x, y, tile, oldTile);
  end;
end;
