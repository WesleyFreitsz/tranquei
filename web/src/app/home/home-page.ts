import { Component, computed, inject } from '@angular/core';
import { WORK } from '../checklist/checklist';
import { Outing } from '../outing';
import { clock } from '../shared/wording';

@Component({
  selector: 'app-home-page',
  templateUrl: './home-page.html',
  styleUrl: './home-page.css',
})
export class HomePage {
  protected readonly outing = inject(Outing);
  protected readonly list = WORK.name;
  protected readonly leftAt = computed(() => {
    const at = this.outing.leftAt();
    return at && clock(at);
  });
}
