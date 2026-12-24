(function () {
    const canvases = document.querySelectorAll('canvas[data-tile]');
    if (!canvases.length) return;

    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const schemeQuery = window.matchMedia('(prefers-color-scheme: light)');

    const HALF_W = 20;
    const BOUND = 21;
    const YAW = -0.42, PITCH = 0.3, LEAN = 0.05;
    const LIGHT = [-0.36, 0.3, 0.88];
    const DARK_INK = [240, 240, 240];
    const LIGHT_INK = [30, 30, 30];

    const BAYER = new Float32Array(64);
    for (let y = 0; y < 8; y++) {
        for (let x = 0; x < 8; x++) {
            let v = 0;
            for (let b = 0; b < 3; b++) {
                const xb = (x >> b) & 1, yb = (y >> b) & 1;
                v = v * 4 + (yb ? 3 - xb * 2 : xb * 2);
            }
            BAYER[y * 8 + x] = (v + 0.5) / 64;
        }
    }

    const clamp01 = v => v < 0 ? 0 : v > 1 ? 1 : v;

    function rect(x, y, hx, hy, r) {
        const qx = Math.abs(x) - hx + r, qy = Math.abs(y) - hy + r;
        const mx = qx > 0 ? qx : 0, my = qy > 0 ? qy : 0;
        return Math.sqrt(mx * mx + my * my) + Math.min(Math.max(qx, qy), 0) - r;
    }

    function line(x, y, ax, ay, bx, by) {
        const px = x - ax, py = y - ay, dx = bx - ax, dy = by - ay;
        const h = clamp01((px * dx + py * dy) / (dx * dx + dy * dy));
        const ex = px - dx * h, ey = py - dy * h;
        return Math.sqrt(ex * ex + ey * ey);
    }

    function smin(a, b, k) {
        const h = Math.max(k - Math.abs(a - b), 0) / k;
        return Math.min(a, b) - h * h * k * 0.25;
    }

    function slab(d, z, h, r) {
        const a = d + r, b = Math.abs(z) - h + r;
        const ma = a > 0 ? a : 0, mb = b > 0 ? b : 0;
        return Math.min(Math.max(a, b), 0) + Math.sqrt(ma * ma + mb * mb) - r;
    }

    function apps(x, y, z) {
        const cx = Math.max(-1, Math.min(1, Math.round(x / 10)));
        const cy = Math.max(-1, Math.min(1, Math.round(y / 10)));
        let best = 1e9;
        for (let i = 0; i < 2; i++) {
            const gx = i ? 1 : cx, gy = i ? 1 : cy;
            const lift = gx === 1 && gy === 1 ? 3.2 : 0;
            const d = slab(rect(x - gx * 10, y - gy * 10, 4.2, 4.2, 1.5), z - lift, 2.6, 0.9);
            if (d < best) best = d;
        }
        return best;
    }

    const PULSE = [[-17, -1], [-9, -1], [-4.5, 10], [2, -11.5], [6.5, 3.5], [9, -1], [17, -1]];

    function pulse(x, y, z) {
        let d = 1e9;
        for (let i = 0; i < PULSE.length - 1; i++) {
            const a = PULSE[i], b = PULSE[i + 1];
            const s = line(x, y, a[0], a[1], b[0], b[1]);
            if (s < d) d = s;
        }
        return slab(d - 2, z, 3, 0.7);
    }

    function code(x, y, z) {
        const ax = Math.abs(x);
        const arrow = Math.min(line(ax, y, 9.2, 8.2, 16.6, 0), line(ax, y, 16.6, 0, 9.2, -8.2));
        const slash = line(x, y, -3, -10.5, 3, 10.5);
        return Math.min(slab(arrow - 2.1, z, 3, 0.9), slab(slash - 2.1, z, 3, 0.9));
    }

    function pad(x, y, z) {
        const ax = Math.abs(x);
        let s = rect(x, y - 3.2, 14.5, 7, 6);
        s = smin(s, line(ax, y, 11.8, 1.5, 14.4, -8.6) - 4.4, 4);
        let d = slab(s, z, 3.6, 1.4);
        if (z < 0) return d;

        const lx = x + 8.8, by = y - 4.4;
        const stick = Math.sqrt((ax - 4.4) * (ax - 4.4) + (y + 2.2) * (y + 2.2));
        const cross = Math.min(rect(lx, by, 3.6, 1.3, 0.2), rect(lx, by, 1.3, 3.6, 0.2));
        const qx = Math.abs(x - 8.8), qy = Math.abs(by);
        const bx = qx > qy ? qx - 2.8 : qx, bz = qx > qy ? qy : qy - 2.8;
        const button = Math.sqrt(bx * bx + bz * bz);

        d = Math.max(d, -slab(Math.min(cross - 0.75, button - 1.95, stick - 3.4), z - 5, 3.6, 0.1));
        d = Math.min(d, slab(cross, z - 2.4, 1.5, 0.2));
        d = Math.min(d, slab(button - 1.15, z - 2.4, 1.5, 0.3));
        return Math.min(d, slab(stick - 2.3, z - 3, 2.4, 0.6));
    }

    const SHAPES = { apps, pulse, code, pad };

    function matrix(yaw, pitch, lean) {
        const cy = Math.cos(yaw), sy = Math.sin(yaw);
        const cx = Math.cos(pitch), sx = Math.sin(pitch);
        const cz = Math.cos(lean), sz = Math.sin(lean);
        const a = [cy, 0, sy, sx * sy, cx, -sx * cy, -cx * sy, sx, cx * cy];
        return [
            cz * a[0] - sz * a[3], cz * a[1] - sz * a[4], cz * a[2] - sz * a[5],
            sz * a[0] + cz * a[3], sz * a[1] + cz * a[4], sz * a[2] + cz * a[5],
            a[6], a[7], a[8]
        ];
    }

    const ll = Math.hypot(LIGHT[0], LIGHT[1], LIGHT[2]);
    const LX = LIGHT[0] / ll, LY = LIGHT[1] / ll, LZ = LIGHT[2] / ll;
    const hl = Math.hypot(LX, LY, LZ + 1);
    const HX = LX / hl, HY = LY / hl, HZ = (LZ + 1) / hl;

    function shade(map, R, cols, rows, lum, depth) {
        const dx = -R[6], dy = -R[7], dz = -R[8];
        const lx = R[0] * LX + R[3] * LY + R[6] * LZ;
        const ly = R[1] * LX + R[4] * LY + R[7] * LZ;
        const lz = R[2] * LX + R[5] * LY + R[8] * LZ;
        const unit = 2 * HALF_W / cols;

        for (let py = 0; py < rows; py++) {
            const yv = (rows / 2 - py - 0.5) * unit;
            for (let px = 0; px < cols; px++) {
                const idx = py * cols + px;
                lum[idx] = -1;
                depth[idx] = -1e3;
                const xv = (px + 0.5 - cols / 2) * unit;
                const r2 = xv * xv + yv * yv;
                if (r2 >= BOUND * BOUND) continue;

                const half = Math.sqrt(BOUND * BOUND - r2);
                const ox = R[0] * xv + R[3] * yv + R[6] * half;
                const oy = R[1] * xv + R[4] * yv + R[7] * half;
                const oz = R[2] * xv + R[5] * yv + R[8] * half;

                let t = 0, found = false;
                if (dz < 0 && oz > 8) t = (oz - 8) / -dz;
                for (let i = 0; i < 60; i++) {
                    const d = map(ox + dx * t, oy + dy * t, oz + dz * t);
                    if (d < 0.02) { found = true; break; }
                    t += d * 0.95;
                    if (t > 2 * half) break;
                }
                if (!found) continue;

                const x = ox + dx * t, y = oy + dy * t, z = oz + dz * t;
                const e = 0.05;
                const n1 = map(x + e, y - e, z - e), n2 = map(x - e, y - e, z + e);
                const n3 = map(x - e, y + e, z - e), n4 = map(x + e, y + e, z + e);
                let nx = n1 - n2 - n3 + n4, ny = -n1 - n2 + n3 + n4, nz = -n1 + n2 - n3 + n4;
                const nl = Math.hypot(nx, ny, nz) || 1;
                nx /= nl; ny /= nl; nz /= nl;

                let occ = 0, w = 1;
                for (let k = 1; k <= 4; k++) {
                    const h = 0.6 * k;
                    occ += (h - map(x + nx * h, y + ny * h, z + nz * h)) * w;
                    w *= 0.6;
                }
                const ao = clamp01(1 - 0.34 * occ);

                let shadow = 1, s = 0.25;
                const sx = x + nx * 0.1, sy = y + ny * 0.1, sz = z + nz * 0.1;
                for (let k = 0; k < 16; k++) {
                    const h = map(sx + lx * s, sy + ly * s, sz + lz * s);
                    if (h < 0.01) { shadow = 0; break; }
                    const q = 7 * h / s;
                    if (q < shadow) shadow = q;
                    s += h > 0.25 ? h : 0.25;
                    if (s > 30) break;
                }

                const vx = R[0] * nx + R[1] * ny + R[2] * nz;
                const vy = R[3] * nx + R[4] * ny + R[5] * nz;
                const vz = R[6] * nx + R[7] * ny + R[8] * nz;
                const diff = Math.max(0, vx * LX + vy * LY + vz * LZ);
                const spec = Math.pow(Math.max(0, vx * HX + vy * HY + vz * HZ), 24);
                const rim = Math.pow(1 - Math.max(0, vz), 3);
                lum[idx] = clamp01(0.1 + 0.78 * diff * (0.15 + 0.85 * shadow) * ao + 0.28 * spec * shadow + 0.14 * rim * ao);
                depth[idx] = half - t;
            }
        }
    }

    const tiles = [...canvases].filter(c => SHAPES[c.dataset.tile]).map(canvas => ({
        canvas,
        ctx: canvas.getContext('2d'),
        map: SHAPES[canvas.dataset.tile],
        exact: null, cols: 0, rows: 0, cell: 4, dot: 3,
        yaw: 0, pitch: 0, toYaw: 0, toPitch: 0,
        visible: false, dirty: true, running: false, last: 0
    }));

    function resize(tile) {
        const box = tile.canvas.getBoundingClientRect();
        if (!box.width || !box.height) return;
        const dpr = window.devicePixelRatio || 1;
        const w = tile.exact ? tile.exact[0] : Math.round(box.width * dpr);
        const h = tile.exact ? tile.exact[1] : Math.round(box.height * dpr);
        if (w === tile.canvas.width && h === tile.canvas.height && tile.cols) return;
        tile.canvas.width = w;
        tile.canvas.height = h;
        tile.cell = Math.max(3, Math.round(2.3 * dpr));
        tile.dot = tile.cell - Math.max(1, Math.round(tile.cell / 5));
        tile.cols = Math.ceil(w / tile.cell);
        tile.rows = Math.ceil(h / tile.cell);
        tile.lum = new Float32Array(tile.cols * tile.rows);
        tile.depth = new Float32Array(tile.cols * tile.rows);
        tile.img = tile.ctx.createImageData(w, h);
        tile.out = new Uint32Array(tile.img.data.buffer);
        tile.dirty = true;
    }

    function pack(ink, alpha) {
        return ((alpha << 24) | (ink[2] << 16) | (ink[1] << 8) | ink[0]) >>> 0;
    }

    function draw(tile) {
        if (!tile.cols) return;
        tile.dirty = false;
        const { cols, rows, cell, dot, lum, depth, out } = tile;
        const w = tile.canvas.width, h = tile.canvas.height;
        shade(tile.map, matrix(YAW + tile.yaw, PITCH + tile.pitch, LEAN), cols, rows, lum, depth);

        const dark = !document.body.classList.contains('light-theme');
        const ink = pack(dark ? DARK_INK : LIGHT_INK, 255);
        const faint = pack(dark ? DARK_INK : LIGHT_INK, 60);
        out.fill(0);

        for (let py = 0; py < rows; py++) {
            for (let px = 0; px < cols; px++) {
                const idx = py * cols + px;
                const threshold = BAYER[((py & 7) << 3) | (px & 7)];
                let color = 0;

                if (lum[idx] < 0) {
                    const kx = (px + 0.5) / cols * 2 - 1, ky = (py + 0.5) / rows * 2 - 1;
                    const f = clamp01((kx * kx + ky * ky - 0.75) / 1.25);
                    if (f * f * 0.9 > threshold) color = faint;
                } else {
                    const inner = px > 0 && px < cols - 1 && py > 0 && py < rows - 1;
                    const zc = depth[idx];
                    let near = -1e3, far = 1e3;
                    if (inner) {
                        const a = depth[idx - 1], b = depth[idx + 1], c = depth[idx - cols], d = depth[idx + cols];
                        near = Math.max(a, b, c, d);
                        far = Math.min(a, b, c, d);
                    }
                    if (near > zc + 1.6) continue;
                    const edge = far < -500;
                    let v = lum[idx];
                    v = clamp01((v - 0.1) / 0.68);
                    v = v * v * (3 - 2 * v);
                    if (edge || v > threshold) color = ink;
                }
                if (!color) continue;

                const x0 = px * cell, y0 = py * cell;
                const x1 = Math.min(w, x0 + dot), y1 = Math.min(h, y0 + dot);
                for (let y = y0; y < y1; y++) {
                    for (let x = x0; x < x1; x++) out[y * w + x] = color;
                }
            }
        }
        tile.ctx.putImageData(tile.img, 0, 0);
    }

    function frame(tile, now) {
        if (!tile.running) return;
        if (now - tile.last > 32) {
            tile.last = now;
            tile.yaw += (tile.toYaw - tile.yaw) * 0.22;
            tile.pitch += (tile.toPitch - tile.pitch) * 0.22;
            const rest = Math.abs(tile.toYaw - tile.yaw) + Math.abs(tile.toPitch - tile.pitch) < 0.004;
            if (rest) {
                tile.yaw = tile.toYaw;
                tile.pitch = tile.toPitch;
                tile.running = false;
            }
            draw(tile);
        }
        if (tile.running) requestAnimationFrame(t => frame(tile, t));
    }

    function turn(tile, yaw, pitch) {
        tile.toYaw = yaw;
        tile.toPitch = pitch;
        if (tile.running) return;
        tile.running = true;
        requestAnimationFrame(t => frame(tile, t));
    }

    function refresh(tile) {
        resize(tile);
        if (tile.visible && tile.dirty) draw(tile);
    }

    tiles.forEach(tile => {
        const card = tile.canvas.closest('.tile') || tile.canvas;

        if ('ResizeObserver' in window) {
            const observer = new ResizeObserver(entries => {
                const size = entries[entries.length - 1].devicePixelContentBoxSize;
                tile.exact = size && size[0].inlineSize ? [size[0].inlineSize, size[0].blockSize] : null;
                refresh(tile);
            });
            try {
                observer.observe(tile.canvas, { box: 'device-pixel-content-box' });
            } catch (e) {
                observer.observe(tile.canvas);
            }
        } else {
            window.addEventListener('resize', () => refresh(tile));
        }

        if ('IntersectionObserver' in window) {
            new IntersectionObserver(entries => {
                tile.visible = entries[entries.length - 1].isIntersecting;
                refresh(tile);
            }, { rootMargin: '300px 0px' }).observe(tile.canvas);
        } else {
            tile.visible = true;
            refresh(tile);
        }

        if (!reducedMotion) {
            card.addEventListener('pointermove', e => {
                if (e.pointerType !== 'mouse') return;
                const box = card.getBoundingClientRect();
                turn(tile, ((e.clientX - box.left) / box.width - 0.5) * 1.1, ((e.clientY - box.top) / box.height - 0.5) * 0.6);
            }, { passive: true });
            card.addEventListener('pointerleave', () => turn(tile, 0, 0));
        }
    });

    if (schemeQuery.addEventListener) {
        schemeQuery.addEventListener('change', () => {
            requestAnimationFrame(() => tiles.forEach(tile => {
                tile.dirty = true;
                refresh(tile);
            }));
        });
    }
})();
