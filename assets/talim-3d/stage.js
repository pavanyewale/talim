// Connects the Flutter app to the 3D engine in talim-3d.js. Phones load this
// through stage.html in a web view; the web build loads it into its own page.
// Settings arrive as JSON: {id, gender, bare, flip, tall, mus, angle, speed}.
window.TalimStage = {
  create: function (canvas, json, say) {
    var now = JSON.parse(json), view = null, on = {}, timer = 0;
    // Flutter handles touch so its own buttons can sit on top of the figure.
    // Keep the engine's drag handlers and call them from drag() below.
    canvas.addEventListener = function (type, f) { on[type] = f; };
    canvas.removeEventListener = function (type, f) { if (on[type] === f) delete on[type]; };
    canvas.setPointerCapture = function () {};
    canvas.style.cssText = 'display:block;width:100%;height:100%;pointer-events:none;opacity:0;transition:opacity .2s';

    function tell(message) { say(JSON.stringify(message)); }
    function turn() {
      if (now.angle !== 'free') view.view(now.angle === 'turn' ? '' : now.angle);
    }
    function start() {
      view = GYM.mount(canvas, {
        id: now.id, gender: now.gender, bare: now.bare, flip: now.flip, tall: now.tall,
        mus: now.mus || undefined, onCue: function (i) { tell({ cue: i }); }
      });
      if (now.speed !== 1) view.speed(now.speed);
      if (now.angle !== 'turn') turn();
      canvas.style.opacity = 1;
      // The engine retries for about six seconds before 3D counts as missing.
      clearTimeout(timer);
      if (!view.alive()) timer = setTimeout(function () {
        if (canvas.isConnected && !view.alive()) tell({ failed: true });
      }, 7000);
    }
    start();

    return {
      update: function (json) {
        var old = now;
        now = JSON.parse(json);
        if (String(old.mus) !== String(now.mus)) { view.destroy(); start(); return; }
        if (old.gender !== now.gender) view.look(now.gender);
        if (old.tall !== now.tall) view.tall(now.tall);
        if (old.speed !== now.speed) view.speed(now.speed);
        if (old.id !== now.id || old.bare !== now.bare || old.flip !== now.flip) {
          view.set(now.id, { bare: now.bare, flip: now.flip });
          if (now.angle !== 'turn') turn();
        } else if (old.angle !== now.angle) turn();
      },
      // type is pointerdown, pointermove or pointerup.
      drag: function (type, x, y) {
        if (on[type]) on[type]({ clientX: x, clientY: y, pointerId: 1, stopPropagation: function () {} });
      },
      // Zooms by a factor around the point x, y and moves by dx, dy, all in screen units. soft glides there.
      zoom: function (by, x, y, dx, dy, soft) { view.zoom(by, x, y, dx, dy, soft); },
      fit: function () { view.zoom(undefined, 0, 0, 0, 0, true); },
      destroy: function () { clearTimeout(timer); view.destroy(); }
    };
  }
};
