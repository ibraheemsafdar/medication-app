import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditMedicationScreen extends StatefulWidget {
  final Map<String, dynamic> medication;
  const EditMedicationScreen({super.key, required this.medication});

  @override
  State<EditMedicationScreen> createState() => _EditMedicationScreenState();
}

class _EditMedicationScreenState extends State<EditMedicationScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController nameCtrl;
  late TextEditingController dosageCtrl;
  String? frequency;
  TimeOfDay? selectedTime;
  bool loading = false;

  final List<String> frequencies = ['Daily', 'Weekly', 'Monthly'];

  @override
  void initState() {
    super.initState();
    nameCtrl = TextEditingController(text: widget.medication['name']);
    dosageCtrl = TextEditingController(text: widget.medication['dosage']);
    frequency = widget.medication['frequency'];
    final timeStr = widget.medication['time'] ?? '08:00';
    final parts = timeStr.split(':');
    selectedTime = TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
    );

    if (time != null) {
      setState(() {
        selectedTime = time;
      });
    }
  }

  Future<void> _updateMedication() async {
    if (!_formKey.currentState!.validate() || selectedTime == null || frequency == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all fields')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final response = await Supabase.instance.client
          .from('medications')
          .update({
        'name': nameCtrl.text,
        'dosage': dosageCtrl.text,
        'frequency': frequency,
        'time':
        '${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}',
      })
          .eq('id', widget.medication['id'])
          .select();

      if (response == null || (response is List && response.isEmpty)) {
        throw Exception('Failed to update medication');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Medication updated successfully')),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating medication: $e')),
      );
    }

    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Medication')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Medicine Name'),
                validator: (val) => val!.isEmpty ? 'Enter medicine name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: dosageCtrl,
                decoration: const InputDecoration(labelText: 'Dosage'),
                validator: (val) => val!.isEmpty ? 'Enter dosage' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: frequency,
                items: frequencies
                    .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                    .toList(),
                onChanged: (val) => setState(() => frequency = val),
                decoration: const InputDecoration(labelText: 'Frequency'),
                validator: (val) => val == null ? 'Select frequency' : null,
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(selectedTime == null
                    ? 'Select Time'
                    : 'Time: ${selectedTime!.format(context)}'),
                trailing: const Icon(Icons.access_time),
                onTap: _pickTime,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: loading ? null : _updateMedication,
                child: loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Update Medication'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
