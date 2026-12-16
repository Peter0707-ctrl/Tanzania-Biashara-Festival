import 'dart:convert';
import 'dart:typed_data';

/// Minimal ISO/IEC 18004 Byte-mode QR Code matrix generator (Versions 1..6, ECC Level M).
/// Guaranteed deterministic QR generation offline with zero external pub dependencies.
class TbfQrMatrix {
  final int size;
  final List<List<bool>> modules;

  const TbfQrMatrix._(this.size, this.modules);

  static const List<int> _dataCodewordsM = [0, 16, 28, 44, 64, 86, 108];
  static const List<int> _ecCodewordsM = [0, 10, 16, 26, 18, 24, 16];
  static const List<int> _numBlocksM = [0, 1, 1, 1, 2, 2, 4];
  static const List<List<int>> _alignPos = [
    [],
    [],
    [6, 18],
    [6, 22],
    [6, 26],
    [6, 30],
    [6, 34],
  ];

  factory TbfQrMatrix.encode(String text) {
    final data = Uint8List.fromList(utf8.encode(text));
    var version = 1;
    while (version <= 6 && data.length + 2 > _dataCodewordsM[version]) {
      version++;
    }
    if (version > 6) {
      throw ArgumentError('QR payload too long (${data.length} bytes)');
    }
    final capBytes = _dataCodewordsM[version];
    final bits = <int>[];
    void pushBits(int val, int len) {
      for (var i = len - 1; i >= 0; i--) {
        bits.add((val >> i) & 1);
      }
    }

    // Byte mode indicator (0100) + 8-bit char count (versions 1..9)
    pushBits(0x4, 4);
    pushBits(data.length, 8);
    for (final b in data) {
      pushBits(b, 8);
    }
    // Terminator
    final maxBits = capBytes * 8;
    for (var i = 0; i < 4 && bits.length < maxBits; i++) {
      bits.add(0);
    }
    while (bits.length % 8 != 0) {
      bits.add(0);
    }
    var padIdx = 0;
    while (bits.length < maxBits) {
      pushBits(padIdx.isEven ? 0xEC : 0x11, 8);
      padIdx++;
    }

    final dataBytes = List<int>.generate(capBytes, (i) {
      var v = 0;
      for (var b = 0; b < 8; b++) {
        v = (v << 1) | bits[i * 8 + b];
      }
      return v;
    });

    final ecLen = _ecCodewordsM[version];
    final blocksCount = _numBlocksM[version];
    final blockLen = capBytes ~/ blocksCount;
    final dataBlocks = <List<int>>[];
    final ecBlocks = <List<int>>[];
    for (var i = 0; i < blocksCount; i++) {
      final slice = dataBytes.sublist(i * blockLen, (i + 1) * blockLen);
      dataBlocks.add(slice);
      ecBlocks.add(_rsRemainder(slice, ecLen));
    }

    final interleaved = <int>[];
    for (var i = 0; i < blockLen; i++) {
      for (var b = 0; b < blocksCount; b++) {
        interleaved.add(dataBlocks[b][i]);
      }
    }
    for (var i = 0; i < ecLen; i++) {
      for (var b = 0; b < blocksCount; b++) {
        interleaved.add(ecBlocks[b][i]);
      }
    }

    final sz = version * 4 + 17;
    final grid = List.generate(sz, (_) => List<bool?>.filled(sz, null));
    final isFunc = List.generate(sz, (_) => List<bool>.filled(sz, false));

    void setFunc(int r, int c, bool dark) {
      if (r >= 0 && r < sz && c >= 0 && c < sz) {
        grid[r][c] = dark;
        isFunc[r][c] = true;
      }
    }

    void drawFinder(int top, int left) {
      for (var dr = -1; dr <= 7; dr++) {
        for (var dc = -1; dc <= 7; dc++) {
          final r = top + dr;
          final c = left + dc;
          if (r < 0 || r >= sz || c < 0 || c >= sz) continue;
          final dist = dr.clamp(-1, 7);
          final inBorder = dr == -1 || dr == 7 || dc == -1 || dc == 7;
          final dark = !inBorder &&
              (dist == 0 ||
                  dr == 6 ||
                  dc == 0 ||
                  dc == 6 ||
                  (dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4));
          setFunc(r, c, dark);
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(0, sz - 7);
    drawFinder(sz - 7, 0);

    // Alignment patterns
    final pos = _alignPos[version];
    for (final r in pos) {
      for (final c in pos) {
        if ((r == 6 && c == 6) || (r == 6 && c == sz - 7) || (r == sz - 7 && c == 6)) {
          continue;
        }
        for (var dr = -2; dr <= 2; dr++) {
          for (var dc = -2; dc <= 2; dc++) {
            final dark = dr.abs() == 2 || dc.abs() == 2 || (dr == 0 && dc == 0);
            setFunc(r + dr, c + dc, dark);
          }
        }
      }
    }

    // Timing patterns & dark module
    for (var i = 8; i < sz - 8; i++) {
      if (!isFunc[6][i]) setFunc(6, i, i.isEven);
      if (!isFunc[i][6]) setFunc(i, 6, i.isEven);
    }
    setFunc(sz - 8, 8, true);

    // Reserve format strips
    for (var i = 0; i < 9; i++) {
      if (i != 6) {
        isFunc[8][i] = true;
        isFunc[i][8] = true;
      }
    }
    for (var i = 0; i < 8; i++) {
      isFunc[8][sz - 1 - i] = true;
      if (i < 7) isFunc[sz - 1 - i][8] = true;
    }

    // Place data bits in zig-zag
    var bitIdx = 0;
    final totalBits = interleaved.length * 8;
    var up = true;
    for (var col = sz - 1; col >= 1; col -= 2) {
      if (col == 6) col--;
      for (var step = 0; step < sz; step++) {
        final r = up ? sz - 1 - step : step;
        for (var dc = 0; dc < 2; dc++) {
          final c = col - dc;
          if (!isFunc[r][c]) {
            var dark = false;
            if (bitIdx < totalBits) {
              dark = ((interleaved[bitIdx >> 3] >> (7 - (bitIdx & 7))) & 1) == 1;
              bitIdx++;
            }
            grid[r][c] = dark;
          }
        }
      }
      up = !up;
    }

    // Choose best mask 0..7 (minimum penalty)
    var bestMask = 0;
    var bestScore = 1 << 30;
    List<List<bool>>? bestModules;

    for (var mask = 0; mask < 8; mask++) {
      final candidate = List.generate(sz, (r) {
        return List.generate(sz, (c) {
          final raw = grid[r][c] ?? false;
          if (isFunc[r][c]) return raw;
          final inv = switch (mask) {
            0 => (r + c) % 2 == 0,
            1 => r % 2 == 0,
            2 => c % 3 == 0,
            3 => (r + c) % 3 == 0,
            4 => ((r ~/ 2) + (c ~/ 3)) % 2 == 0,
            5 => ((r * c) % 2) + ((r * c) % 3) == 0,
            6 => (((r * c) % 2) + ((r * c) % 3)) % 2 == 0,
            _ => (((r + c) % 2) + ((r * c) % 3)) % 2 == 0,
          };
          return inv ? !raw : raw;
        });
      });
      _applyFormatBits(candidate, sz, mask);
      final score = _penalty(candidate, sz);
      if (score < bestScore) {
        bestScore = score;
        bestMask = mask;
        bestModules = candidate;
      }
    }

    final finalGrid = bestModules!;
    _applyFormatBits(finalGrid, sz, bestMask);
    return TbfQrMatrix._(sz, finalGrid);
  }

  static void _applyFormatBits(List<List<bool>> m, int sz, int mask) {
    // Error correction M = 00 -> data = (0 << 3) | mask
    final data = mask & 7;
    var rem = data;
    for (var i = 0; i < 10; i++) {
      rem = (rem << 1) ^ (((rem >> 9) & 1) * 0x537);
    }
    final fmt = ((data << 10) | rem) ^ 0x5412;
    // Strip 1 (top-left): bit 14 at (8,0) .. bit 0 at (0,8)
    const rCoords1 = [8, 8, 8, 8, 8, 8, 8, 8, 7, 5, 4, 3, 2, 1, 0];
    const cCoords1 = [0, 1, 2, 3, 4, 5, 7, 8, 8, 8, 8, 8, 8, 8, 8];
    for (var i = 0; i < 15; i++) {
      final bit = ((fmt >> (14 - i)) & 1) == 1;
      m[rCoords1[i]][cCoords1[i]] = bit;
    }
    // Strip 2: bit 14..8 at bottom-left col 8, bit 7..0 at top-right row 8
    for (var i = 0; i < 7; i++) {
      m[sz - 1 - i][8] = ((fmt >> (14 - i)) & 1) == 1;
    }
    for (var i = 0; i < 8; i++) {
      m[8][sz - 8 + i] = ((fmt >> (7 - i)) & 1) == 1;
    }
  }

  static int _penalty(List<List<bool>> m, int sz) {
    var score = 0;
    for (var r = 0; r < sz; r++) {
      var run = 1;
      for (var c = 1; c < sz; c++) {
        if (m[r][c] == m[r][c - 1]) {
          run++;
          if (run == 5) {
            score += 3;
          } else if (run > 5) {
            score += 1;
          }
        } else {
          run = 1;
        }
      }
    }
    for (var c = 0; c < sz; c++) {
      var run = 1;
      for (var r = 1; r < sz; r++) {
        if (m[r][c] == m[r - 1][c]) {
          run++;
          if (run == 5) {
            score += 3;
          } else if (run > 5) {
            score += 1;
          }
        } else {
          run = 1;
        }
      }
    }
    for (var r = 0; r < sz - 1; r++) {
      for (var c = 0; c < sz - 1; c++) {
        final v = m[r][c];
        if (m[r][c + 1] == v && m[r + 1][c] == v && m[r + 1][c + 1] == v) {
          score += 3;
        }
      }
    }
    return score;
  }

  static List<int> _rsRemainder(List<int> data, int ecLen) {
    final gen = _rsGenerator(ecLen);
    final res = List<int>.filled(ecLen, 0);
    for (final b in data) {
      final factor = b ^ res[0];
      for (var i = 0; i < ecLen - 1; i++) {
        res[i] = res[i + 1];
      }
      res[ecLen - 1] = 0;
      for (var i = 0; i < ecLen; i++) {
        res[i] ^= _gfMul(gen[i], factor);
      }
    }
    return res;
  }

  static List<int> _rsGenerator(int degree) {
    var result = List<int>.filled(degree, 0);
    result[degree - 1] = 1;
    var root = 1;
    for (var i = 0; i < degree; i++) {
      for (var j = 0; j < degree; j++) {
        result[j] = _gfMul(result[j], root);
        if (j + 1 < degree) result[j] ^= result[j + 1];
      }
      root = _gfMul(root, 0x02);
    }
    return result;
  }

  static int _gfMul(int x, int y) {
    var z = 0;
    for (var i = 7; i >= 0; i--) {
      z = (z << 1) ^ ((z >> 7) * 0x11D);
      z ^= ((y >> i) & 1) * x;
    }
    return z;
  }
}
