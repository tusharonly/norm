import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:norm/src/models/habit_model.dart';

class ImportExportService {
  Future<String?> exportHabits(List<HabitModel> habits) async {
    try {
      final habitsJson = habits.map((h) => h.toMap()).toList();
      final jsonString = JsonEncoder.withIndent('  ').convert(habitsJson);

      final timestamp = DateFormat(
        'yyyy-MM-dd_HH-mm-ss',
      ).format(DateTime.now());
      final filename = 'norm_habits_export_$timestamp.json';

      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Save habits export',
        fileName: filename,
        bytes: utf8.encode(jsonString),
        mimeType: 'application/json',
      );

      if (savedUri == null) {
        return null;
      }

      debugPrint('Habits exported successfully to: $savedUri');
      return savedUri.toString();
    } catch (e, stackTrace) {
      debugPrint('Error exporting habits: $e');
      debugPrint(stackTrace.toString());
      return null;
    }
  }

  Future<List<HabitModel>> importHabits() async {
    try {
      final pickedFile = await FilePicker.pickFile(
        dialogTitle: 'Select habits export file',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (pickedFile == null) {
        throw Exception('No file selected');
      }

      final jsonString = utf8.decode(await pickedFile.readAsBytes());

      final dynamic jsonData = json.decode(jsonString);

      if (jsonData is! List) {
        throw Exception('Invalid file format: Expected a list of habits');
      }

      final habits = <HabitModel>[];
      for (var i = 0; i < jsonData.length; i++) {
        try {
          final habitMap = jsonData[i] as Map<String, dynamic>;
          final habit = HabitModel.fromMap(habitMap);
          habits.add(habit);
        } catch (e) {
          throw Exception('Invalid habit data at index $i: $e');
        }
      }

      if (habits.isEmpty) {
        throw Exception('No valid habits found in file');
      }

      debugPrint('Successfully imported ${habits.length} habits');
      return habits;
    } on FormatException catch (e) {
      debugPrint('JSON parsing error: $e');
      throw Exception(
        'Invalid JSON format: File is corrupted or not a valid export',
      );
    } catch (e) {
      debugPrint('Error importing habits: $e');
      rethrow;
    }
  }
}
