import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/notification_service.dart';

class MedicationService {
  final SupabaseClient supabase = Supabase.instance.client;

  // Fetch all medications for the current user
  Future<List<Map<String, dynamic>>> fetchMedications() async {
    final user = supabase.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final meds = await supabase
        .from('medications')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(meds);
  }

  // Add a new medication
  Future<void> addMedication({
    required String name,
    required String dosage,
    required String frequency,
    required TimeOfDay time,
  }) async {
    final user = supabase.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final insertedData = await supabase
        .from('medications')
        .insert({
      'user_id': user.id,
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'time':
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
    })
        .select();

    if (insertedData.isEmpty) throw Exception('Failed to insert medication');

    final medId = insertedData.first['id'].toString();

    // Schedule notification
    await NotificationService().scheduleDailyNotification(medId, name, time);
  }

  // Edit a medication
  Future<void> editMedication({
    required String id,
    required String name,
    required String dosage,
    required String frequency,
    required TimeOfDay time,
  }) async {
    final updatedData = await supabase
        .from('medications')
        .update({
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'time':
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
    })
        .eq('id', id)
        .select();

    if (updatedData.isEmpty) throw Exception('Failed to update medication');

    // Reschedule notification
    await NotificationService().scheduleDailyNotification(id, name, time);
  }

  // Delete a medication
  Future<void> deleteMedication(String id) async {
    // Cancel the notification first
    await NotificationService().cancelNotification(id.hashCode & 0x7FFFFFFF);
    // Then delete from database
    await supabase.from('medications').delete().eq('id', id);
  }

  // Auto-mark missed medications
  Future<void> markMissedMedications() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final today = DateTime.now().toIso8601String().split('T')[0];

    final meds = await supabase
        .from('medications')
        .select('id, name, time, frequency')
        .eq('user_id', user.id);

    for (var med in meds) {
      final medId = med['id'];
      final timeStr = med['time'] ?? '00:00';
      final parts = timeStr.split(':');
      final medTime = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );

      if (DateTime.now().isAfter(medTime)) {
        final hist = await supabase
            .from('medication_history')
            .select()
            .eq('medication_id', medId)
            .eq('user_id', user.id)
            .eq('date', today);

        if (hist.isEmpty) {
          await supabase.from('medication_history').insert({
            'medication_id': medId,
            'user_id': user.id,
            'status': 'missed',
            'date': today,
          });
        }
      }
    }
  }

  // Mark medication as taken or snoozed manually
  Future<void> markMedicationStatus(String medId, String status) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    final today = DateTime.now().toIso8601String().split('T')[0];
    await supabase.from('medication_history').insert({
      'medication_id': medId,
      'user_id': user.id,
      'status': status,
      'date': today,
    });
    if (status == 'snoozed') {
      // Reschedule notification for 10 minutes later
      final med = await supabase.from('medications').select().eq('id', medId).maybeSingle();
      if (med != null) {
        final name = med['name'] ?? 'Medication';
        final now = DateTime.now();
        final snoozeTime = TimeOfDay(hour: now.hour, minute: now.minute + 10);
        await NotificationService().scheduleDailyNotification(medId, name, snoozeTime);
      }
    }
  }
}
