// 管理者メニュー「装備ドット絵エディタ」(Admin::EquipmentPixelArtsController#edit) のクライアント側ロジック。
// クリック/ドラッグで塗れる簡易エディタ兼リアルタイム描画。design/pixel_art_preview.htmlと同じ考え方で、
// 位置+色のグリッドをそのまま編集し、保存時にEquipmentMaster#pixel_grid(改行区切りの文字列)として送る。
document.addEventListener('DOMContentLoaded', function () {
  var canvas = document.getElementById('pixel-grid-canvas');
  if (!canvas) return;

  var rows = parseInt(canvas.dataset.rows, 10);
  var cols = parseInt(canvas.dataset.cols, 10);
  var grid = JSON.parse(canvas.dataset.grid);
  var palette = JSON.parse(canvas.dataset.palette);
  var templates = JSON.parse(canvas.dataset.templates);

  var textarea = document.getElementById('pixel-grid-text');
  var hiddenInput = document.getElementById('pixel-grid-input');
  var currentSymbol = 'F';
  var isPainting = false;

  function charAt(x, y) {
    var row = grid[y] || '';
    return row[x] || '.';
  }

  function cellAt(x, y) {
    return canvas.querySelector('[data-x="' + x + '"][data-y="' + y + '"]');
  }

  function paintCellElement(cell, symbol) {
    var color = palette[symbol];
    cell.style.background = color || '#fff';
  }

  function setChar(x, y, symbol) {
    var row = (grid[y] || '.'.repeat(cols)).split('');
    while (row.length <= x) row.push('.');
    row[x] = symbol;
    grid[y] = row.join('');
    paintCellElement(cellAt(x, y), symbol);
    syncText();
  }

  function syncText() {
    var text = grid.join('\n');
    if (textarea) textarea.value = text;
    if (hiddenInput) hiddenInput.value = text;
  }

  function buildCanvas() {
    canvas.innerHTML = '';
    canvas.style.gridTemplateColumns = 'repeat(' + cols + ', 20px)';
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        (function (x, y) {
          var cell = document.createElement('div');
          cell.className = 'pixel-cell';
          cell.dataset.x = x;
          cell.dataset.y = y;
          paintCellElement(cell, charAt(x, y));
          cell.addEventListener('mousedown', function (e) {
            e.preventDefault();
            isPainting = true;
            setChar(x, y, currentSymbol);
          });
          cell.addEventListener('mouseenter', function () {
            if (isPainting) setChar(x, y, currentSymbol);
          });
          canvas.appendChild(cell);
        })(x, y);
      }
    }
  }

  document.addEventListener('mouseup', function () {
    isPainting = false;
  });

  var paletteButtons = document.querySelectorAll('.pixel-palette-btn');
  paletteButtons.forEach(function (btn) {
    btn.addEventListener('click', function () {
      currentSymbol = btn.dataset.symbol;
      paletteButtons.forEach(function (b) {
        b.classList.remove('active');
      });
      btn.classList.add('active');
    });
  });
  if (paletteButtons.length > 0) paletteButtons[0].classList.add('active');

  document.querySelectorAll('[data-template]').forEach(function (btn) {
    btn.addEventListener('click', function () {
      var template = templates[btn.dataset.template];
      if (!template) return;
      grid = template.slice();
      buildCanvas();
      syncText();
    });
  });

  var applyTextBtn = document.getElementById('apply-text');
  if (applyTextBtn) {
    applyTextBtn.addEventListener('click', function () {
      grid = textarea.value.replace(/\r/g, '').split('\n');
      rows = grid.length;
      cols = Math.max.apply(null, grid.map(function (r) { return r.length; }));
      buildCanvas();
      syncText();
    });
  }

  var clearBtn = document.getElementById('clear-grid');
  if (clearBtn) {
    clearBtn.addEventListener('click', function () {
      grid = new Array(rows).fill('.'.repeat(cols));
      buildCanvas();
      syncText();
    });
  }

  // カスタムカラー('1'〜'6'): ピッカーで色を変えると、パレット・スウォッチ・既に塗られている
  // 同じ記号のマスすべてがその場で塗り替わる(リアルタイム描画)
  var customPaletteInput = document.getElementById('custom-palette-input');

  function syncCustomPalette() {
    if (!customPaletteInput) return;
    var custom = {};
    document.querySelectorAll('.custom-color-input').forEach(function (input) {
      custom[input.dataset.symbol] = input.value;
    });
    customPaletteInput.value = JSON.stringify(custom);
  }

  function repaintSymbol(symbol) {
    for (var y = 0; y < rows; y++) {
      var row = grid[y] || '';
      for (var x = 0; x < row.length; x++) {
        if (row[x] === symbol) paintCellElement(cellAt(x, y), symbol);
      }
    }
  }

  document.querySelectorAll('.custom-color-input').forEach(function (input) {
    input.addEventListener('input', function () {
      var symbol = input.dataset.symbol;
      palette[symbol] = input.value;
      var swatch = document.getElementById('custom-swatch-' + symbol);
      if (swatch) swatch.style.background = input.value;
      repaintSymbol(symbol);
      syncCustomPalette();
    });
  });

  buildCanvas();
  syncText();
  syncCustomPalette();
});
