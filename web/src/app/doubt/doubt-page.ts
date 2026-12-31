import { Component, inject } from '@angular/core';
import { HouseDrawing } from '../house/house-drawing';
import { Outing } from '../outing';

@Component({
  selector: 'app-doubt-page',
  imports: [HouseDrawing],
  templateUrl: './doubt-page.html',
  styleUrl: './doubt-page.css',
})
export class DoubtPage {
  protected readonly outing = inject(Outing);
}
