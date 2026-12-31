import { Component, computed, input } from '@angular/core';

interface Coat {
  readonly light: string;
  readonly base: string;
  readonly dark: string;
  readonly chest: string;
  readonly eyes: string;
  readonly striped: boolean;
}

const COATS: readonly Coat[] = [
  {
    light: '#5b606e',
    base: '#2b2e38',
    dark: '#14161d',
    chest: '#e9edf2',
    eyes: '#e9c64b',
    striped: false,
  },
  {
    light: '#f5b063',
    base: '#d67f32',
    dark: '#8e4a17',
    chest: '#fbe3c2',
    eyes: '#86b354',
    striped: true,
  },
];

@Component({
  selector: 'svg[app-cat]',
  template: `
    <svg:ellipse cx="57" cy="117" rx="39" ry="7" fill="#1a2a40" opacity="0.35" />
    <svg:path
      d="M70 113C94 118 106 98 94 84"
      fill="none"
      [attr.stroke]="coat().striped ? '#8e4a17' : '#1d1f28'"
      stroke-width="10"
      stroke-linecap="round"
    />
    <svg:path
      d="M28 118C14 100 20 72 35 58C24 52 20 42 22 31Q19 18 21 7Q31 11 38 19Q50 15 62 19Q69 11 79 7Q81 18 78 31C80 42 76 52 65 58C80 72 86 100 72 118Z"
      [attr.fill]="coat().base"
    />
    <svg:path
      d="M28 118C14 100 20 72 35 58C24 52 20 42 22 31Q19 18 21 7Q31 11 38 19Q50 15 62 19Q58 40 40 60Q30 90 38 118Z"
      [attr.fill]="coat().light"
      opacity="0.45"
    />
    @if (coat().striped) {
      <svg:path
        d="M27 76 35 78.5M24 87 33 89.5M23 98 32 100.5M73 76 65 78.5M76 87 67 89.5M77 98 68 100.5M43 20V26M50 19V26M57 20V26"
        [attr.stroke]="coat().dark"
        stroke-width="3.4"
        stroke-linecap="round"
        opacity="0.6"
      />
    }
    <svg:ellipse cx="50" cy="82" rx="13" ry="21" [attr.fill]="coat().chest" opacity="0.92" />
    <svg:path
      d="M43 98V118M57 98V118"
      [attr.stroke]="coat().dark"
      stroke-width="1.6"
      stroke-linecap="round"
      opacity="0.8"
    />
    <svg:path d="M25 23 24 12 35 21ZM75 23 76 12 65 21Z" fill="#d99a93" opacity="0.8" />
    <svg:ellipse cx="50" cy="46.5" rx="10" ry="6.5" [attr.fill]="coat().chest" />
    @if (calm()) {
      <svg:path
        d="M33 34Q38.5 40 44 34M56 34Q61.5 40 67 34"
        fill="none"
        [attr.stroke]="coat().eyes"
        stroke-width="2.2"
        stroke-linecap="round"
        opacity="0.85"
      />
    } @else {
      @for (x of [38.5, 61.5]; track x) {
        <svg:ellipse [attr.cx]="x" cy="35" rx="6.2" ry="5.8" [attr.fill]="coat().dark" />
        <svg:ellipse [attr.cx]="x" cy="35" rx="5.2" ry="4.8" [attr.fill]="coat().eyes" />
        <svg:ellipse [attr.cx]="x" cy="35" rx="1.8" ry="4.2" fill="#10131a" />
        <svg:circle [attr.cx]="x - 1.8" cy="33" r="1.3" fill="#ffffff" opacity="0.9" />
      }
    }
    <svg:path
      d="M39 44 22 42.5M39 47.5 22 49.5M61 44 78 42.5M61 47.5 78 49.5"
      stroke="#ffffff"
      stroke-width="0.8"
      opacity="0.6"
    />
    <svg:path d="M47 41.5H53L50 45Z" fill="#c4736c" />
    <svg:path
      d="M45.5 48Q48 50 50 47Q52 50 54.5 48"
      fill="none"
      stroke="#4a3530"
      stroke-width="1.1"
    />
    <svg:path
      d="M35 57Q50 66 65 57"
      fill="none"
      stroke="#8e3b2e"
      stroke-width="4"
      stroke-linecap="round"
    />
    <svg:circle cx="50" cy="67" r="4.6" fill="url(#brass)" />
  `,
  host: { viewBox: '10 0 96 126' },
})
export class Cat {
  readonly index = input.required<number>();
  readonly calm = input(false);
  protected readonly coat = computed(() => COATS[this.index()]);
}
