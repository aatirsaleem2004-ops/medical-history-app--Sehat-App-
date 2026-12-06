import 'package:flutter_test/flutter_test.dart';
import 'package:medical_history_app/models/appointment.dart';
import 'package:medical_history_app/models/attachment.dart';
import 'package:medical_history_app/models/blood_donation.dart';
import 'package:medical_history_app/models/lab_report.dart';
import 'package:medical_history_app/models/medical_record.dart';
import 'package:medical_history_app/models/medication.dart';
import 'package:medical_history_app/models/patient_profile.dart';
import 'package:medical_history_app/models/vital.dart';

void main() {
  group('PatientProfile', () {
    test('JSON round-trip preserves all fields', () {
      final profile = PatientProfile(
        name: 'Aatir Saleem',
        dateOfBirth: DateTime(1990, 5, 14),
        bloodGroup: 'O+',
        allergies: ['Penicillin'],
        emergencyContactName: 'Sara',
        emergencyContactPhone: '+92 300 1234567',
        doctorName: 'Dr. Khan',
        doctorPhone: '+92 21 3456789',
        notes: 'Test notes',
      );
      final restored = PatientProfile.fromJson(profile.toJson());
      expect(restored.id, profile.id);
      expect(restored.name, 'Aatir Saleem');
      expect(restored.dateOfBirth, DateTime(1990, 5, 14));
      expect(restored.bloodGroup, 'O+');
      expect(restored.allergies, ['Penicillin']);
      expect(restored.emergencyContactName, 'Sara');
      expect(restored.emergencyContactPhone, '+92 300 1234567');
      expect(restored.doctorName, 'Dr. Khan');
      expect(restored.doctorPhone, '+92 21 3456789');
      expect(restored.notes, 'Test notes');
    });

    test('fromJson tolerates missing keys', () {
      final restored = PatientProfile.fromJson({'id': 'abc'});
      expect(restored.id, 'abc');
      expect(restored.name, '');
      expect(restored.allergies, isEmpty);
      expect(restored.dateOfBirth, isNull);
    });

    test('copyWith overrides selected fields', () {
      final profile = PatientProfile(name: 'Old');
      final updated = profile.copyWith(name: 'New', bloodGroup: 'A+');
      expect(updated.id, profile.id);
      expect(updated.name, 'New');
      expect(updated.bloodGroup, 'A+');
    });
  });

  group('MedicalRecord', () {
    test('JSON round-trip preserves all fields', () {
      final record = MedicalRecord(
        title: 'Annual checkup',
        date: DateTime(2024, 3, 12, 10, 30),
        category: RecordCategory.visit,
        description: 'Routine cardiology evaluation.',
        doctor: 'Dr. Chen',
        tags: ['Cardiology', 'Routine'],
        attachmentIds: ['att-1'],
      );
      final restored = MedicalRecord.fromJson(record.toJson());
      expect(restored.id, record.id);
      expect(restored.title, 'Annual checkup');
      expect(restored.date, DateTime(2024, 3, 12, 10, 30));
      expect(restored.category, RecordCategory.visit);
      expect(restored.description, 'Routine cardiology evaluation.');
      expect(restored.doctor, 'Dr. Chen');
      expect(restored.tags, ['Cardiology', 'Routine']);
      expect(restored.attachmentIds, ['att-1']);
    });

    test('unknown category falls back to note', () {
      expect(RecordCategory.fromName('nope'), RecordCategory.note);
      expect(RecordCategory.fromName(null), RecordCategory.note);
    });
  });

  group('Medication', () {
    test('JSON round-trip preserves all fields', () {
      final med = Medication(
        name: 'Atorvastatin',
        strength: '20 mg',
        schedule: 'Morning 8:00 AM',
        instruction: '1 tablet with breakfast',
        category: 'Heart Health',
        prescriber: 'Dr. Vance',
        pharmacy: 'City Pharmacy',
        pharmacyPhone: '555-0100',
        takenDates: ['2024-10-01', '2024-10-02'],
        refillInfo: 'Refills: 2 left',
      );
      final restored = Medication.fromJson(med.toJson());
      expect(restored.id, med.id);
      expect(restored.name, 'Atorvastatin');
      expect(restored.strength, '20 mg');
      expect(restored.schedule, 'Morning 8:00 AM');
      expect(restored.instruction, '1 tablet with breakfast');
      expect(restored.category, 'Heart Health');
      expect(restored.prescriber, 'Dr. Vance');
      expect(restored.pharmacy, 'City Pharmacy');
      expect(restored.pharmacyPhone, '555-0100');
      expect(restored.takenDates, ['2024-10-01', '2024-10-02']);
      expect(restored.refillInfo, 'Refills: 2 left');
      expect(restored.takenOn('2024-10-01'), isTrue);
      expect(restored.takenOn('2024-10-03'), isFalse);
    });
  });

  group('LabReport', () {
    test('JSON round-trip preserves metrics and fields', () {
      final report = LabReport(
        title: 'Lipid Profile',
        lab: 'Quest Diagnostics',
        date: DateTime(2024, 2, 15),
        category: LabCategory.blood,
        metrics: const [
          LabMetric(
            label: 'LDL',
            value: '138',
            unit: 'mg/dL',
            ref: '< 100',
            normal: false,
          ),
          LabMetric(label: 'HDL', value: '58', unit: 'mg/dL', ref: '> 40'),
        ],
        impression: 'Slightly elevated LDL.',
        radiologist: 'Dr. Rivera',
        attachmentIds: ['att-9'],
      );
      final restored = LabReport.fromJson(report.toJson());
      expect(restored.id, report.id);
      expect(restored.title, 'Lipid Profile');
      expect(restored.lab, 'Quest Diagnostics');
      expect(restored.date, DateTime(2024, 2, 15));
      expect(restored.category, LabCategory.blood);
      expect(restored.metrics.length, 2);
      expect(restored.metrics[0].label, 'LDL');
      expect(restored.metrics[0].normal, isFalse);
      expect(restored.metrics[1].normal, isTrue);
      expect(restored.impression, 'Slightly elevated LDL.');
      expect(restored.radiologist, 'Dr. Rivera');
      expect(restored.attachmentIds, ['att-9']);
    });

    test('unknown lab category falls back to general', () {
      expect(LabCategory.fromName('nope'), LabCategory.general);
    });
  });

  group('Appointment', () {
    test('JSON round-trip preserves all fields', () {
      final appointment = Appointment(
        doctor: 'Dr. Emily Chen',
        type: 'Cardiology Follow-up',
        dateTime: DateTime(2026, 11, 2, 10, 30),
        location: 'St. Jude Clinic, Suite 402',
        notes: 'Bring previous ECG.',
        status: AppointmentStatus.upcoming,
      );
      final restored = Appointment.fromJson(appointment.toJson());
      expect(restored.id, appointment.id);
      expect(restored.doctor, 'Dr. Emily Chen');
      expect(restored.type, 'Cardiology Follow-up');
      expect(restored.dateTime, DateTime(2026, 11, 2, 10, 30));
      expect(restored.location, 'St. Jude Clinic, Suite 402');
      expect(restored.notes, 'Bring previous ECG.');
      expect(restored.status, AppointmentStatus.upcoming);
    });
  });

  group('Vital', () {
    test('JSON round-trip preserves all fields', () {
      final vital = Vital(
        type: VitalType.bloodPressure,
        value: '120/80',
        unit: 'mmHg',
        status: 'Optimal',
        measuredAt: DateTime(2026, 10, 10, 8, 15),
        note: 'After rest',
      );
      final restored = Vital.fromJson(vital.toJson());
      expect(restored.id, vital.id);
      expect(restored.type, VitalType.bloodPressure);
      expect(restored.value, '120/80');
      expect(restored.unit, 'mmHg');
      expect(restored.status, 'Optimal');
      expect(restored.measuredAt, DateTime(2026, 10, 10, 8, 15));
      expect(restored.note, 'After rest');
    });

    test('vital types carry labels and default units', () {
      expect(VitalType.heartRate.label, 'Heart Rate');
      expect(VitalType.heartRate.defaultUnit, 'bpm');
      expect(VitalType.temperature.defaultUnit, '°C');
      expect(VitalType.fromName('nope'), VitalType.heartRate);
    });
  });

  group('BloodDonation', () {
    test('JSON round-trip preserves all fields', () {
      final donation = BloodDonation(
        date: DateTime(2024, 6, 1),
        location: 'City Blood Bank',
        notes: 'Whole blood',
      );
      final restored = BloodDonation.fromJson(donation.toJson());
      expect(restored.id, donation.id);
      expect(restored.date, DateTime(2024, 6, 1));
      expect(restored.location, 'City Blood Bank');
      expect(restored.notes, 'Whole blood');
    });
  });

  group('Attachment', () {
    test('JSON round-trip preserves all fields', () {
      final attachment = Attachment(
        driveFileId: 'drive-file-123',
        fileName: 'report.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 420000,
        uploadedAt: DateTime(2024, 6, 1, 12),
        ownerRecordId: 'rec-1',
        ownerKind: 'labReport',
      );
      final restored = Attachment.fromJson(attachment.toJson());
      expect(restored.id, attachment.id);
      expect(restored.driveFileId, 'drive-file-123');
      expect(restored.fileName, 'report.pdf');
      expect(restored.mimeType, 'application/pdf');
      expect(restored.sizeBytes, 420000);
      expect(restored.uploadedAt, DateTime(2024, 6, 1, 12));
      expect(restored.ownerRecordId, 'rec-1');
      expect(restored.ownerKind, 'labReport');
    });
  });

  test('generated ids are unique', () {
    final a =
        Medication(name: 'A', strength: '1', schedule: 'x', instruction: '');
    final b =
        Medication(name: 'A', strength: '1', schedule: 'x', instruction: '');
    expect(a.id, isNotEmpty);
    expect(a.id, isNot(equals(b.id)));
  });
}
