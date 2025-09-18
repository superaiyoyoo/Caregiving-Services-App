import 'package:cloud_firestore/cloud_firestore.dart';
import '../components/caregiverClass.dart';

class CaregiverService {
  // Firestore instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection reference
  Query<Map<String, dynamic>> get _caregiversCollection => _firestore.collection('users').where('role', isEqualTo: 'seeker');

  // Get all caregivers
  Future<List<Caregiver>> getCaregivers() async {
    try {
      final QuerySnapshot snapshot = await _caregiversCollection.get();

      final List<Caregiver> validCaregivers = [];

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        print("Fetched caregiver data: $data");
        print("Name: ${data['name']}, Monthly Salary: ${data['monthlySalary']}, Hourly Salary: ${data['hourlySalary']}");

        List<String> jobTypes = List<String>.from(data['jobTypes'] ?? []);
        double? monthlySalary = data['monthlySalary']?.toDouble();
        double? hourlySalary = data['hourlySalary']?.toDouble();

        bool isValidCaregiver = false;

        print('Caregiver ${data['name']} - jobTypes: $jobTypes, hourly: $hourlySalary, monthly: $monthlySalary');
        if (jobTypes.contains('Full Time')) {
          isValidCaregiver = (monthlySalary ?? 0) > 0 && (hourlySalary ?? 0) == 0;
        } else if (jobTypes.contains('Part Time') || jobTypes.contains('One Time')) {
          isValidCaregiver = (hourlySalary ?? 0) > 0 && (monthlySalary ?? 0) == 0;
        }

        if (isValidCaregiver) {
          validCaregivers.add(Caregiver.fromJson(data));
        } else {
          print("Invalid caregiver skipped: ${data['name']}");
        }
      }

      return validCaregivers;
    } catch (e) {
      print('Error fetching caregivers: $e');
      return [];
    }
  }

  // Filter caregivers by specialization
  Future<List<Caregiver>> getCaregiversByJobCategory(String category) async {
    try {
      final QuerySnapshot snapshot = await _caregiversCollection
          .where('jobCategory', isEqualTo: category)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Caregiver.fromMap(data);
      }).toList();
    } catch (e) {
      print('Error fetching caregivers by specialization: $e');
      return [];
    }
  }
}