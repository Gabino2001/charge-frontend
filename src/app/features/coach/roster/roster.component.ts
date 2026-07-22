import { Component, OnInit, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { AuthService } from '../../../core/services/auth.service';
import { PlayerService } from '../../../core/services/player.service';
import { Player } from '../../../core/models/player.model';
import { ToastService } from '../../../core/services/toast.service';
import { AcwrBadgeComponent } from '../../../shared/components/acwr-badge.component';

@Component({
  selector: 'app-roster',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule, RouterLink, AcwrBadgeComponent],
  templateUrl: './roster.component.html',
})
export class RosterComponent implements OnInit {
  private playerService = inject(PlayerService);
  private fb = inject(FormBuilder);
  private toast = inject(ToastService);
  authService = inject(AuthService);
  private router = inject(Router);

  players = signal<Player[]>([]);
  loading = signal(true);
  saving = signal(false);
  showAddForm = signal(false);
  pendingDeleteId = signal<number | null>(null);
  deleting = signal(false);

  form = this.fb.group({
    fullName: ['', Validators.required],
    email: ['', [Validators.required, Validators.email]],
    password: ['', [Validators.required, Validators.minLength(8)]],
    poste: [''],
  });

  ngOnInit(): void {
    this.refresh();
  }

  refresh(): void {
    this.loading.set(true);
    this.playerService.list().subscribe({
      next: (players) => {
        this.players.set(players);
        this.loading.set(false);
      },
      error: () => this.loading.set(false),
    });
  }

  /** Trie l'effectif pour faire remonter en premier les joueurs qui ont besoin d'attention aujourd'hui. */
  sortedPlayers(): Player[] {
    return [...this.players()].sort((a, b) => this.priority(b) - this.priority(a));
  }

  private priority(p: Player): number {
    let score = 0;
    if (p.hasActiveAlerts) score += 8;
    if (p.acwrZone === 'HIGH_RISK') score += 6;
    if (p.acwrZone === 'ELEVATED') score += 3;
    if (!p.wellnessSubmittedToday) score += 2;
    return score;
  }

  playersWithAlerts(): number {
    return this.players().filter((p) => p.hasActiveAlerts).length;
  }

  playersMissingWellness(): number {
    return this.players().filter((p) => !p.wellnessSubmittedToday).length;
  }

  submit(): void {
    if (this.form.invalid) return;
    this.saving.set(true);
    this.playerService.create(this.form.getRawValue() as any).subscribe({
      next: () => {
        this.saving.set(false);
        this.showAddForm.set(false);
        this.form.reset();
        this.toast.show('Joueur ajouté ✓');
        this.refresh();
      },
      error: () => this.saving.set(false),
    });
  }

  confirmDelete(playerId: number): void {
    this.deleting.set(true);
    this.playerService.delete(playerId).subscribe({
      next: () => {
        this.deleting.set(false);
        this.pendingDeleteId.set(null);
        this.players.set(this.players().filter((p) => p.id !== playerId));
        this.toast.show('Joueur supprimé');
      },
      error: () => {
        this.deleting.set(false);
        this.toast.show("Impossible de supprimer ce joueur");
      },
    });
  }
}
