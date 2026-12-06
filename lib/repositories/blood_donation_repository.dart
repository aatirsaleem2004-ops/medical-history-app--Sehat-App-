import '../models/blood_donation.dart';
import '../services/drive_service.dart';
import 'collection_repository.dart';

class BloodDonationRepository extends CollectionRepository<BloodDonation> {
  BloodDonationRepository(DriveService drive)
      : super(
          drive,
          'BloodDonations',
          'donations.json',
          BloodDonation.fromJson,
          (d) => d.toJson(),
        );

  /// Newest first.
  Future<List<BloodDonation>> listNewestFirst() async {
    final items = await list();
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }
}
