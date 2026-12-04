import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/health.dart';
import '../../data/models/player.dart';
import 'format.dart';

PdfColor _red = PdfColor.fromInt(0xFFE5484D);
PdfColor _grey = PdfColor.fromInt(0xFF6B7078);

pw.Widget _title(String text, String subtitle) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: <pw.Widget>[
      pw.Row(children: <pw.Widget>[
        pw.Text('CHARGE', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
        pw.Text('.', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: _red)),
      ]),
      pw.SizedBox(height: 14),
      pw.Text(text, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
      pw.Text(subtitle, style: pw.TextStyle(fontSize: 10, color: _grey)),
      pw.Divider(color: _red, thickness: 1.5),
    ],
  );
}

pw.Widget _table(List<String> headers, List<List<String>> rows) {
  return pw.TableHelper.fromTextArray(
    headers: headers,
    data: rows,
    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
    cellStyle: const pw.TextStyle(fontSize: 9),
    headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
    cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4),
  );
}

/// Fiche de charges (1RM + tableau de %RM) d'un athlète, à partager ou imprimer.
Future<void> shareFichePdf({required String fullName, required List<FicheEntry> fiche}) async {
  final pw.Document doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (pw.Context ctx) => <pw.Widget>[
        _title('Fiche de charges — $fullName', 'Générée le ${Fmt.dayYear(Fmt.today())}'),
        pw.SizedBox(height: 8),
        if (fiche.isEmpty) pw.Text('Aucun test enregistré.'),
        for (final FicheEntry f in fiche) ...<pw.Widget>[
          pw.SizedBox(height: 10),
          pw.Text('${f.exerciseName} — 1RM ${Fmt.kg(f.oneRepMax)} kg', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.Text('Test : ${Fmt.kg(f.weight)} kg × ${f.reps} (${Fmt.dayYearFrom(f.testedAt)})', style: pw.TextStyle(fontSize: 9, color: _grey)),
          pw.SizedBox(height: 4),
          _table(
            <String>['%RM', ...f.rmTable.map((RmEntry e) => '${e.percentage}%')],
            <List<String>>[<String>['kg', ...f.rmTable.map((RmEntry e) => Fmt.kg(e.weight))]],
          ),
        ],
      ],
    ),
  );
  final Uint8List bytes = await doc.save();
  await Printing.sharePdf(bytes: bytes, filename: 'fiche-${fullName.replaceAll(' ', '-').toLowerCase()}.pdf');
}

/// Rapport complet d'un joueur pour le préparateur.
Future<void> shareReportPdf({
  required Player player,
  required List<WellnessEntry> wellness,
  required List<TrainingSession> sessions,
  required List<FicheEntry> fiche,
  required List<Injury> injuries,
  required List<Goal> goals,
}) async {
  final pw.Document doc = pw.Document();
  final List<TrainingSession> rated = sessions.where((TrainingSession s) => s.rpe != null).toList();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (pw.Context ctx) => <pw.Widget>[
        _title('Rapport — ${player.fullName}', '${player.poste ?? 'Joueur'} · généré le ${Fmt.dayYear(Fmt.today())}'),
        pw.SizedBox(height: 10),
        pw.Text('Charge', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        pw.Text('Ratio aigu/chronique : ${Fmt.ratio(player.acwrRatio)} (${player.acwrZone.label})', style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 10),
        pw.Text('1RM', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        _table(
          <String>['Exercice', 'Test', '1RM (kg)', 'Date'],
          fiche.map((FicheEntry f) => <String>[f.exerciseName, '${Fmt.kg(f.weight)} × ${f.reps}', Fmt.kg(f.oneRepMax), Fmt.dayYearFrom(f.testedAt)]).toList(),
        ),
        pw.SizedBox(height: 10),
        pw.Text('Objectifs', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        _table(
          <String>['Exercice', 'Objectif (kg)', 'Actuel (kg)', 'Progression', 'Échéance'],
          goals
              .map((Goal g) => <String>[g.exerciseName, Fmt.kg(g.targetOneRepMax), Fmt.kg(g.currentOneRepMax), g.achieved ? 'Atteint' : '${g.progressPercent ?? 0}%', Fmt.dayYear(g.targetDate)])
              .toList(),
        ),
        pw.SizedBox(height: 10),
        pw.Text('Blessures', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        _table(
          <String>['Blessure', 'Statut', 'Début', 'Fin'],
          injuries.map((Injury i) => <String>[i.title, i.isActive ? 'En cours' : 'Rétabli', Fmt.dayYear(i.startDate), Fmt.dayYear(i.endDate)]).toList(),
        ),
        pw.SizedBox(height: 10),
        pw.Text('Bien-être (30 derniers)', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        _table(
          <String>['Date', 'Humeur', 'Sommeil', 'Fatigue', 'Douleur', 'Stress', 'Zone'],
          wellness
              .take(30)
              .map((WellnessEntry w) => <String>[Fmt.dayYear(w.entryDate), '${w.mood}', '${w.sleep}', '${w.fatigue}', '${w.soreness}', '${w.stress}', w.painLocation ?? ''])
              .toList(),
        ),
        pw.SizedBox(height: 10),
        pw.Text('Séances (RPE)', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        _table(
          <String>['Date', 'N°', 'RPE', 'Durée', 'Charge', 'Commentaire'],
          rated
              .take(30)
              .map((TrainingSession s) => <String>[Fmt.dayYear(s.sessionDate), '${s.sessionNumber}', '${s.rpe}', s.durationMinutes == null ? '' : '${s.durationMinutes} min', s.trainingLoad?.toString() ?? '', s.comment ?? ''])
              .toList(),
        ),
      ],
    ),
  );
  final Uint8List bytes = await doc.save();
  await Printing.sharePdf(bytes: bytes, filename: 'rapport-${player.fullName.replaceAll(' ', '-').toLowerCase()}.pdf');
}
