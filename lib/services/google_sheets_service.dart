import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/gym_models.dart';
import '../utils/formatters.dart';
import 'web_bridge.dart';

class GoogleSheetsSyncResult {
  final GoogleSyncConfig updatedConfig;
  final List<String> syncedSessionIds;
  final List<String> syncedMetricIds;
  final String message;

  const GoogleSheetsSyncResult({
    required this.updatedConfig,
    required this.syncedSessionIds,
    required this.syncedMetricIds,
    required this.message,
  });
}

/// Real Google Drive API v3 + Google Sheets API v4 client using OAuth 2.0
/// with the minimal `drive.file` scope (creates and accesses only the folder
/// and spreadsheet created by GymFlow in the user's Google Drive).
class GoogleSheetsService {
  static const String _scope = 'https://www.googleapis.com/auth/drive.file';
  static const String _driveBase = 'https://www.googleapis.com/drive/v3';
  static const String _sheetsBase = 'https://sheets.googleapis.com/v4';

  String? _accessToken;
  DateTime? _tokenExpiresAt;

  bool get hasValidToken =>
      _accessToken != null &&
      _tokenExpiresAt != null &&
      DateTime.now().isBefore(_tokenExpiresAt!.subtract(const Duration(seconds: 45)));

  Future<String> authenticate({
    required String clientId,
    bool forceConsent = false,
  }) async {
    if (!forceConsent && hasValidToken) {
      return _accessToken!;
    }
    final res = await WebBridge.requestGoogleToken(
      clientId: clientId,
      scope: _scope,
      promptMode: forceConsent ? 'consent' : '',
    );
    _accessToken = res.accessToken;
    _tokenExpiresAt =
        DateTime.now().add(Duration(seconds: res.expiresInSeconds));
    return _accessToken!;
  }

  Future<void> disconnect() async {
    if (_accessToken != null) {
      await WebBridge.revokeGoogleToken(_accessToken!);
    }
    _accessToken = null;
    _tokenExpiresAt = null;
  }

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json; charset=utf-8',
      };

  String _escapeDriveQuery(String value) => value.replaceAll("'", "\\'");

  /// Finds or creates the dedicated folder in Google Drive.
  Future<String> _ensureFolder(String token, String folderName, String? existingId) async {
    if (existingId != null && existingId.isNotEmpty) {
      final check = await http.get(
        Uri.parse('$_driveBase/files/$existingId?fields=id,trashed'),
        headers: _headers(token),
      );
      if (check.statusCode == 200) {
        final data = jsonDecode(check.body) as Map<String, dynamic>;
        if (data['trashed'] != true) return existingId;
      }
    }

    final safeName = _escapeDriveQuery(folderName);
    final query = Uri.encodeQueryComponent(
      "name = '$safeName' and mimeType = 'application/vnd.google-apps.folder' and trashed = false",
    );
    final searchRes = await http.get(
      Uri.parse('$_driveBase/files?q=$query&fields=files(id,name)&pageSize=1'),
      headers: _headers(token),
    );
    if (searchRes.statusCode == 200) {
      final body = jsonDecode(searchRes.body) as Map<String, dynamic>;
      final files = (body['files'] as List?) ?? const [];
      if (files.isNotEmpty) {
        return (files.first as Map<String, dynamic>)['id'] as String;
      }
    }

    final createRes = await http.post(
      Uri.parse('$_driveBase/files?fields=id'),
      headers: _headers(token),
      body: jsonEncode({
        'name': folderName,
        'mimeType': 'application/vnd.google-apps.folder',
      }),
    );
    if (createRes.statusCode < 200 || createRes.statusCode >= 300) {
      throw Exception('No se pudo crear la carpeta en Google Drive (${createRes.statusCode}): ${createRes.body}');
    }
    final created = jsonDecode(createRes.body) as Map<String, dynamic>;
    return created['id'] as String;
  }

  /// Finds or creates the Google Sheet inside the folder with 4 pre-formatted tabs.
  Future<({String id, String url})> _ensureSpreadsheet({
    required String token,
    required String folderId,
    required String spreadsheetName,
    String? existingId,
  }) async {
    if (existingId != null && existingId.isNotEmpty) {
      final check = await http.get(
        Uri.parse('$_driveBase/files/$existingId?fields=id,trashed,webViewLink'),
        headers: _headers(token),
      );
      if (check.statusCode == 200) {
        final data = jsonDecode(check.body) as Map<String, dynamic>;
        if (data['trashed'] != true) {
          final link = (data['webViewLink'] as String?) ??
              'https://docs.google.com/spreadsheets/d/$existingId';
          return (id: existingId, url: link);
        }
      }
    }

    final safeName = _escapeDriveQuery(spreadsheetName);
    final query = Uri.encodeQueryComponent(
      "name = '$safeName' and '$folderId' in parents and mimeType = 'application/vnd.google-apps.spreadsheet' and trashed = false",
    );
    final searchRes = await http.get(
      Uri.parse('$_driveBase/files?q=$query&fields=files(id,webViewLink)&pageSize=1'),
      headers: _headers(token),
    );
    if (searchRes.statusCode == 200) {
      final body = jsonDecode(searchRes.body) as Map<String, dynamic>;
      final files = (body['files'] as List?) ?? const [];
      if (files.isNotEmpty) {
        final f = files.first as Map<String, dynamic>;
        final id = f['id'] as String;
        final link = (f['webViewLink'] as String?) ??
            'https://docs.google.com/spreadsheets/d/$id';
        return (id: id, url: link);
      }
    }

    // Create Google Sheet directly inside the user's GymFlow folder
    final createDriveRes = await http.post(
      Uri.parse('$_driveBase/files?fields=id,webViewLink'),
      headers: _headers(token),
      body: jsonEncode({
        'name': spreadsheetName,
        'mimeType': 'application/vnd.google-apps.spreadsheet',
        'parents': [folderId],
      }),
    );
    if (createDriveRes.statusCode < 200 || createDriveRes.statusCode >= 300) {
      throw Exception('No se pudo crear el Google Sheet (${createDriveRes.statusCode}): ${createDriveRes.body}');
    }
    final created = jsonDecode(createDriveRes.body) as Map<String, dynamic>;
    final spreadsheetId = created['id'] as String;
    final url = (created['webViewLink'] as String?) ??
        'https://docs.google.com/spreadsheets/d/$spreadsheetId';

    await _initializeTabsAndHeaders(token, spreadsheetId);
    return (id: spreadsheetId, url: url);
  }

  Future<void> _initializeTabsAndHeaders(String token, String spreadsheetId) async {
    // Get default sheetId (usually 0) so we can rename Sheet1 -> Registros and add 3 tabs
    final metaRes = await http.get(
      Uri.parse('$_sheetsBase/spreadsheets/$spreadsheetId?fields=sheets.properties'),
      headers: _headers(token),
    );
    int firstSheetId = 0;
    if (metaRes.statusCode == 200) {
      final meta = jsonDecode(metaRes.body) as Map<String, dynamic>;
      final sheets = (meta['sheets'] as List?) ?? const [];
      if (sheets.isNotEmpty) {
        firstSheetId = (((sheets.first as Map<String, dynamic>)['properties']
                    as Map<String, dynamic>)['sheetId'] as num?)
                ?.toInt() ??
            0;
      }
    }

    final batchRes = await http.post(
      Uri.parse('$_sheetsBase/spreadsheets/$spreadsheetId:batchUpdate'),
      headers: _headers(token),
      body: jsonEncode({
        'requests': [
          {
            'updateSheetProperties': {
              'properties': {
                'sheetId': firstSheetId,
                'title': 'Registros',
                'gridProperties': {'frozenRowCount': 1},
              },
              'fields': 'title,gridProperties.frozenRowCount',
            },
          },
          {
            'addSheet': {
              'properties': {
                'title': 'Rutinas',
                'gridProperties': {'frozenRowCount': 1},
              },
            },
          },
          {
            'addSheet': {
              'properties': {
                'title': 'Medidas',
                'gridProperties': {'frozenRowCount': 1},
              },
            },
          },
          {
            'addSheet': {
              'properties': {
                'title': 'Resumen_PRs',
                'gridProperties': {'frozenRowCount': 1},
              },
            },
          },
        ],
      }),
    );

    if (batchRes.statusCode < 200 || batchRes.statusCode >= 300) {
      throw Exception('Error al inicializar pestañas del Sheet: ${batchRes.body}');
    }

    // Write clean headers across all 4 tabs
    await http.post(
      Uri.parse('$_sheetsBase/spreadsheets/$spreadsheetId/values:batchUpdate'),
      headers: _headers(token),
      body: jsonEncode({
        'valueInputOption': 'USER_ENTERED',
        'data': [
          {
            'range': 'Registros!A1:N1',
            'values': [
              [
                'Fecha',
                'Hora',
                'Sesion_ID',
                'Rutina',
                'Ejercicio',
                'Grupo_Muscular',
                'Serie',
                'Peso',
                'Unidad',
                'Reps',
                'Volumen',
                '1RM_Est',
                'Duracion_Min',
                'Notas',
              ]
            ],
          },
          {
            'range': 'Rutinas!A1:F1',
            'values': [
              [
                'Rutina',
                'Descripcion',
                'Ejercicio',
                'Series_Obj',
                'Reps_Obj',
                'Descanso_Seg',
              ]
            ],
          },
          {
            'range': 'Medidas!A1:I1',
            'values': [
              [
                'Fecha',
                'Peso',
                'Unidad',
                'Grasa_%',
                'Cintura_cm',
                'Pecho_cm',
                'Brazo_cm',
                'Muslo_cm',
                'Notas',
              ]
            ],
          },
          {
            'range': 'Resumen_PRs!A1:F1',
            'values': [
              [
                'Ejercicio',
                'Grupo_Muscular',
                'Peso_Max',
                'Reps_en_Max',
                '1RM_Estimado',
                'Fecha_PR',
              ]
            ],
          },
        ],
      }),
    );
  }

  /// Syncs unsynced workout sessions, body metrics, routines catalog, and PR summary.
  Future<GoogleSheetsSyncResult> syncAll({
    required GoogleSyncConfig config,
    required List<WorkoutSession> sessions,
    required List<BodyMetric> metrics,
    required List<RoutineTemplate> routines,
    required List<Exercise> exercises,
    required List<ExercisePR> personalRecords,
    required String weightUnit,
    bool forceConsent = false,
  }) async {
    final token = await authenticate(
      clientId: config.clientId,
      forceConsent: forceConsent,
    );

    final folderId = await _ensureFolder(
      token,
      config.folderName.trim().isEmpty ? 'GymFlow - Rutinas' : config.folderName.trim(),
      config.folderId,
    );

    final sheet = await _ensureSpreadsheet(
      token: token,
      folderId: folderId,
      spreadsheetName: config.spreadsheetName.trim().isEmpty
          ? 'GymFlow_Registros'
          : config.spreadsheetName.trim(),
      existingId: config.spreadsheetId,
    );

    final unsyncedSessions = sessions.where((s) => !s.syncedToSheets).toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    final unsyncedMetrics = metrics.where((m) => !m.syncedToSheets).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    // 1. Append unsynced workout sets to Registros
    final setRows = <List<dynamic>>[];
    for (final session in unsyncedSessions) {
      final durMin = (session.durationSeconds / 60).round();
      for (final ex in session.exercises) {
        for (final set in ex.sets.where((s) => s.completed)) {
          setRows.add([
            Formatters.isoDate(session.startedAt),
            Formatters.timeHHMM(session.startedAt),
            session.id,
            session.routineName,
            ex.exerciseName,
            ex.muscleGroup.label,
            set.setNumber,
            set.weight,
            weightUnit,
            set.reps,
            double.parse(set.volume.toStringAsFixed(1)),
            double.parse(set.estimated1RM.toStringAsFixed(1)),
            durMin,
            set.note.isNotEmpty ? set.note : session.notes,
          ]);
        }
      }
    }

    if (setRows.isNotEmpty) {
      final appendRes = await http.post(
        Uri.parse(
          '$_sheetsBase/spreadsheets/${sheet.id}/values/Registros!A:N:append?valueInputOption=USER_ENTERED&insertDataOption=INSERT_ROWS',
        ),
        headers: _headers(token),
        body: jsonEncode({'values': setRows}),
      );
      if (appendRes.statusCode < 200 || appendRes.statusCode >= 300) {
        throw Exception('Error subiendo registros (${appendRes.statusCode}): ${appendRes.body}');
      }
    }

    // 2. Append unsynced body metrics to Medidas
    final metricRows = unsyncedMetrics
        .map((m) => [
              Formatters.isoDate(m.date),
              m.weight,
              weightUnit,
              m.bodyFatPercent ?? '',
              m.waistCm ?? '',
              m.chestCm ?? '',
              m.armCm ?? '',
              m.thighCm ?? '',
              m.notes,
            ])
        .toList();

    if (metricRows.isNotEmpty) {
      final appendMetricsRes = await http.post(
        Uri.parse(
          '$_sheetsBase/spreadsheets/${sheet.id}/values/Medidas!A:I:append?valueInputOption=USER_ENTERED&insertDataOption=INSERT_ROWS',
        ),
        headers: _headers(token),
        body: jsonEncode({'values': metricRows}),
      );
      if (appendMetricsRes.statusCode < 200 || appendMetricsRes.statusCode >= 300) {
        throw Exception('Error subiendo medidas (${appendMetricsRes.statusCode}): ${appendMetricsRes.body}');
      }
    }

    // 3. Refresh Rutinas & Resumen_PRs snapshot tabs
    final exerciseMap = {for (final e in exercises) e.id: e.name};
    final routineRows = <List<dynamic>>[
      ['Rutina', 'Descripcion', 'Ejercicio', 'Series_Obj', 'Reps_Obj', 'Descanso_Seg'],
    ];
    for (final r in routines) {
      for (final re in r.exercises) {
        routineRows.add([
          r.name,
          r.subtitle,
          exerciseMap[re.exerciseId] ?? re.exerciseId,
          re.targetSets,
          re.targetReps,
          re.restSeconds,
        ]);
      }
    }

    final prRows = <List<dynamic>>[
      ['Ejercicio', 'Grupo_Muscular', 'Peso_Max', 'Reps_en_Max', '1RM_Estimado', 'Fecha_PR'],
      ...personalRecords.map((pr) => [
            pr.exerciseName,
            pr.muscleGroup.label,
            pr.maxWeight,
            pr.repsAtMaxWeight,
            double.parse(pr.estimated1RM.toStringAsFixed(1)),
            Formatters.isoDate(pr.date),
          ]),
    ];

    await http.post(
      Uri.parse('$_sheetsBase/spreadsheets/${sheet.id}/values:batchClear'),
      headers: _headers(token),
      body: jsonEncode({
        'ranges': ['Rutinas!A1:F500', 'Resumen_PRs!A1:F500'],
      }),
    );

    await http.post(
      Uri.parse('$_sheetsBase/spreadsheets/${sheet.id}/values:batchUpdate'),
      headers: _headers(token),
      body: jsonEncode({
        'valueInputOption': 'USER_ENTERED',
        'data': [
          {'range': 'Rutinas!A1', 'values': routineRows},
          {'range': 'Resumen_PRs!A1', 'values': prRows},
        ],
      }),
    );

    final updatedConfig = config.copyWith(
      folderId: folderId,
      spreadsheetId: sheet.id,
      spreadsheetUrl: sheet.url,
      lastSyncAt: DateTime.now(),
    );

    final summaryParts = <String>[];
    if (setRows.isNotEmpty) {
      summaryParts.add('${setRows.length} series nuevas');
    }
    if (metricRows.isNotEmpty) {
      summaryParts.add('${metricRows.length} medidas nuevas');
    }
    final summary = summaryParts.isEmpty
        ? 'Hoja actualizada (${routines.length} rutinas y ${personalRecords.length} PRs)'
        : 'Sincronizado: ${summaryParts.join(' y ')}';

    return GoogleSheetsSyncResult(
      updatedConfig: updatedConfig,
      syncedSessionIds: unsyncedSessions.map((s) => s.id).toList(),
      syncedMetricIds: unsyncedMetrics.map((m) => m.id).toList(),
      message: summary,
    );
  }
}
