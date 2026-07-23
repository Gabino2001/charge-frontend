import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';
import { RpeResponse, RpeStatus, SubmitRpeRequest } from '../models/rpe.model';

@Injectable({ providedIn: 'root' })
export class RpeService {
  private readonly baseUrl = `${environment.apiUrl}/api`;

  constructor(private http: HttpClient) {}

  /** Côté joueur : statut du RPE du jour. */
  todayStatus(): Observable<RpeStatus> {
    return this.http.get<RpeStatus>(`${this.baseUrl}/rpe/today`);
  }

  submit(request: SubmitRpeRequest): Observable<RpeResponse> {
    return this.http.post<RpeResponse>(`${this.baseUrl}/rpe`, request);
  }

  /** Corrige le RPE déjà soumis aujourd'hui (erreur de saisie). */
  update(request: SubmitRpeRequest): Observable<RpeResponse> {
    return this.http.put<RpeResponse>(`${this.baseUrl}/rpe`, request);
  }

  /** Côté préparateur : historique de RPE d'un joueur de l'effectif. */
  historyForPlayer(playerId: number): Observable<RpeResponse[]> {
    return this.http.get<RpeResponse[]>(`${this.baseUrl}/players/${playerId}/rpe`);
  }
}
