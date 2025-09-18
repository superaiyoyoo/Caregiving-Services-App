import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OfferService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get offers for job seeker (caregiver)
  Stream<List<Map<String, dynamic>>> getOffersForJobSeeker() {
    // Get current user email
    final String? caregiverEmail = _auth.currentUser?.email;

    if (caregiverEmail == null) {
      // Return empty list if not logged in
      return Stream.value([]);
    }

    return _firestore
        .collection('offers')
        .where('Caregiver Email', isEqualTo: caregiverEmail)
        // .where('status', isEqualTo: 'OFFERED') // Only get OFFERED status
        .where('status', whereIn: ['OFFERED', 'DECLINED'])
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data();
        data['id'] = doc.id; // Include document ID for reference
        return data;
      }).toList();
    });
  }

  // Get offers sent by job provider
  Stream<List<Map<String, dynamic>>> getOffersByJobProvider() {
    // Get current user ID
    final String? providerId = _auth.currentUser?.uid;

    if (providerId == null) {
      // Return empty list if not logged in
      return Stream.value([]);
    }

    return _firestore
        .collection('offers')
        .where('providerId', isEqualTo: providerId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data();
        data['id'] = doc.id; // Include document ID for reference
        return data;
      }).toList();
    });
  }

  // Update offer status
  Future<bool> updateOfferStatus(String offerId, String status) async {
    try {
      await _firestore.collection('offers').doc(offerId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      print('Error updating offer status: $e');
      return false;
    }
  }

  // Accept an offer
  Future<bool> acceptOffer(String offerId) async {
    try {
      // Get the current user (job seeker)
      final seeker = _auth.currentUser;
      if (seeker == null) return false;

      // Get the offer document
      final offerDoc = await _firestore.collection('offers').doc(offerId).get();
      if (!offerDoc.exists) return false;

      final offerData = offerDoc.data() as Map<String, dynamic>;
      final providerId = offerData['providerId'];

      // Use a batch write to perform all operations atomically
      final batch = _firestore.batch();

      // 1. Update the offer status
      batch.update(offerDoc.reference, {
        'status': 'HIRED',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 2. Create a document in the provider's hiredJobs collection
      final providerJobRef = _firestore
          .collection('users')
          .doc(providerId)
          .collection('hiredJobs')
          .doc(offerId);

      batch.set(providerJobRef, {
        'status': 'HIRED',
        'hiredAt': FieldValue.serverTimestamp(),
        'applicantRef': _firestore.collection('users').doc(seeker.uid),
        'jobRef': offerDoc.reference, // Reference to the offer document'
        'jobData': offerData, // Copy the relevant job data
      });

      // 3. Create a document in the seeker's appliedJobs collection
      // This will be read by the OngoingTab
      final seekerJobRef = _firestore
          .collection('users')
          .doc(seeker.uid)
          .collection('appliedJobs')
          .doc(offerId);

      batch.set(seekerJobRef, {
        'status': 'ACCEPTED',
        'acceptedAt': FieldValue.serverTimestamp(),
        'job': offerData, // Copy the job data
      });

      // Commit all operations
      await batch.commit();
      return true;

    } catch (e) {
      print('Error accepting offer: $e');
      return false;
    }
  }

  Future<bool> declineOffer(String offerId) async {
    try {
      final offerDoc = _firestore.collection('offers').doc(offerId);

      // Simply update the status in the offers collection
      // No need to create documents in other collections
      await offerDoc.update({
        'status': 'DECLINED',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      print('Error declining offer: $e');
      return false;
    }
  }

  // Decline an offer
  // Future<bool> declineOffer(String offerId) async {
  //   return updateOfferStatus(offerId, 'REJECTED');
  // }
}