import { CanvasTexture, RepeatWrapping, SRGBColorSpace } from 'three';

type Pen = CanvasRenderingContext2D;

export function random(seed: number): () => number {
  let state = seed;
  return () => {
    state = (state * 16807) % 2147483647;
    return state / 2147483647;
  };
}

function texture(width: number, height: number, draw: (pen: Pen) => void): CanvasTexture {
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const pen = canvas.getContext('2d');
  if (!pen) throw new Error('Canvas 2D indisponível');
  draw(pen);
  const result = new CanvasTexture(canvas);
  result.colorSpace = SRGBColorSpace;
  result.wrapS = result.wrapT = RepeatWrapping;
  result.anisotropy = 8;
  return result;
}

function speckle(pen: Pen, size: number, count: number, seed: number, tones: string[]): void {
  const next = random(seed);
  for (let index = 0; index < count; index++) {
    pen.fillStyle = tones[index % tones.length];
    const radius = 1 + next() * 5;
    pen.beginPath();
    pen.ellipse(next() * size, next() * size, radius * 2.4, radius, next() * 3, 0, 7);
    pen.fill();
  }
}

export function plaster(): CanvasTexture {
  return texture(512, 512, (pen) => {
    pen.fillStyle = '#eef1f2';
    pen.fillRect(0, 0, 512, 512);
    speckle(pen, 512, 900, 5, ['rgba(120,136,152,.05)', 'rgba(255,255,255,.35)']);
  });
}

export function wood(base: string, grain: string, seed: number): CanvasTexture {
  const next = random(seed);
  return texture(256, 512, (pen) => {
    pen.fillStyle = base;
    pen.fillRect(0, 0, 256, 512);
    for (let line = 0; line < 90; line++) {
      const x = next() * 256;
      const sway = (next() - 0.5) * 26;
      pen.strokeStyle = grain;
      pen.globalAlpha = 0.08 + next() * 0.3;
      pen.lineWidth = 0.6 + next() * 2.4;
      pen.beginPath();
      pen.moveTo(x, 0);
      pen.bezierCurveTo(x + sway, 170, x - sway, 340, x, 512);
      pen.stroke();
    }
    pen.globalAlpha = 1;
  });
}

export function grass(): CanvasTexture {
  const next = random(11);
  return texture(512, 512, (pen) => {
    pen.fillStyle = '#6b7a45';
    pen.fillRect(0, 0, 512, 512);
    for (let blade = 0; blade < 5200; blade++) {
      const [x, y] = [next() * 512, next() * 512];
      pen.strokeStyle = `hsl(${70 + next() * 28} ${26 + next() * 16}% ${28 + next() * 24}%)`;
      pen.lineWidth = 1 + next();
      pen.beginPath();
      pen.moveTo(x, y);
      pen.lineTo(x + (next() - 0.5) * 9, y - 5 - next() * 9);
      pen.stroke();
    }
  });
}

export function mosaicPavement(): CanvasTexture {
  const size = 512;
  const cell = 16;
  const next = random(29);
  return texture(size, size, (pen) => {
    pen.fillStyle = '#8f8a82';
    pen.fillRect(0, 0, size, size);
    for (let y = 0; y < size; y += cell) {
      for (let x = 0; x < size; x += cell) {
        const wave = 128 + Math.sin((x / size) * Math.PI * 2) * 62;
        const dark = Math.abs((y % 256) - wave) < 46;
        const light = dark ? 22 + next() * 10 : 76 + next() * 12;
        pen.fillStyle = `hsl(${dark ? 214 : 38} ${dark ? 12 : 14}% ${light}%)`;
        const inset = 1 + next() * 1.6;
        pen.beginPath();
        pen.roundRect(x + inset, y + inset, cell - inset * 1.8, cell - inset * 1.8, 3);
        pen.fill();
      }
    }
  });
}

export function asphalt(): CanvasTexture {
  return texture(256, 256, (pen) => {
    pen.fillStyle = '#474c55';
    pen.fillRect(0, 0, 256, 256);
    speckle(pen, 256, 700, 17, ['rgba(20,24,32,.22)', 'rgba(190,196,206,.12)']);
  });
}

export function roofRows(): CanvasTexture {
  const next = random(41);
  return texture(256, 256, (pen) => {
    pen.fillStyle = '#6d3320';
    pen.fillRect(0, 0, 256, 256);
    for (let y = 0; y < 256; y += 64) {
      for (let x = 0; x < 256; x += 32) {
        pen.fillStyle = `hsl(${14 + next() * 6} ${46 + next() * 12}% ${36 + next() * 11}%)`;
        pen.beginPath();
        pen.roundRect(x + 2, y + 4, 27, 66, 12);
        pen.fill();
      }
    }
  });
}

export function fur(base: string, stripe: string | null): CanvasTexture {
  const next = random(7);
  return texture(256, 256, (pen) => {
    pen.fillStyle = base;
    pen.fillRect(0, 0, 256, 256);
    if (!stripe) return;
    pen.strokeStyle = stripe;
    pen.lineCap = 'round';
    for (let y = 18; y < 256; y += 27) {
      for (const x of [40, 168]) {
        pen.lineWidth = 7 + next() * 4;
        pen.beginPath();
        pen.moveTo(x, y);
        pen.quadraticCurveTo(x + 34, y + 9, x + 66, y - 2);
        pen.stroke();
      }
    }
  });
}

export function plaque(text: string): CanvasTexture {
  return texture(256, 160, (pen) => {
    pen.fillStyle = '#1f5280';
    pen.fillRect(0, 0, 256, 160);
    pen.strokeStyle = '#f2f5f7';
    pen.lineWidth = 7;
    pen.strokeRect(14, 14, 228, 132);
    pen.fillStyle = '#ffffff';
    pen.font = "700 104px 'Sansita', Georgia, serif";
    pen.textAlign = 'center';
    pen.textBaseline = 'middle';
    pen.fillText(text, 128, 86);
  });
}

export function identityCard(): CanvasTexture {
  return texture(256, 170, (pen) => {
    pen.fillStyle = '#dfe9df';
    pen.fillRect(0, 0, 256, 170);
    pen.fillStyle = '#3f7a5c';
    pen.fillRect(0, 0, 256, 34);
    pen.fillStyle = '#8fa3b3';
    pen.fillRect(18, 52, 66, 86);
    pen.fillStyle = '#5b6f80';
    pen.beginPath();
    pen.arc(51, 84, 17, 0, 7);
    pen.fill();
    pen.fillRect(28, 108, 46, 30);
    pen.fillStyle = '#7b8f85';
    for (const [y, width] of [
      [58, 128],
      [82, 104],
      [106, 118],
      [130, 70],
    ]) {
      pen.fillRect(104, y, width, 9);
    }
  });
}

export function glow(): CanvasTexture {
  return texture(128, 128, (pen) => {
    const halo = pen.createRadialGradient(64, 64, 0, 64, 64, 64);
    halo.addColorStop(0, 'rgba(255,214,140,.95)');
    halo.addColorStop(0.18, 'rgba(255,184,92,.42)');
    halo.addColorStop(0.5, 'rgba(255,160,64,.1)');
    halo.addColorStop(1, 'rgba(255,150,50,0)');
    pen.fillStyle = halo;
    pen.fillRect(0, 0, 128, 128);
  });
}
