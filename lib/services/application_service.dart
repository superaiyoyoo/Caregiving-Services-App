import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ApplicationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<bool> applyForJob({
    required String jobId,
    required String? providerId,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;

      // Create references
      final jobRef = _firestore
          .collection('users')
          .doc(providerId)
          .collection('postJobs')
          .doc(jobId);

      print('Job ID: $jobId, Provider ID: $providerId');
      print('Job Ref: $jobRef');

      final applicantRef = _firestore
          .collection('users')
          .doc(currentUser.uid);

      final providerRef = _firestore
          .collection('users')
          .doc(providerId);

      // Add to provider's applications
      final applicationDoc = await _firestore
          .collection('users')
          .doc(providerId)
          .collection('applications')
          .add({
        'jobRef': jobRef,
        'applicantRef': applicantRef,
        'status': 'PENDING',
        'appliedAt': FieldValue.serverTimestamp(),
      });

      // Add to seeker's appliedJobs
      await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('appliedJobs')
          .doc(jobRef.id)
          .set({
        'jobRef': jobRef,
        'providerRef': providerRef,
        'status': 'PENDING',
        'appliedAt': FieldValue.serverTimestamp(),
        'applicationId': applicationDoc.id, // For easy reference
      });

      return true;
    } catch (e) {
      print('Error applying for job: $e');
      return false;
    }
  }

  Stream<List<Application>> getApplicationsForProvider() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return const Stream.empty();

    return _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('applications')
        .orderBy('appliedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final applications = <Application>[];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final job = await _resolveJob(data['jobRef']);
        final applicant = await _resolveUser(data['applicantRef']);
        applications.add(Application(
          id: doc.id,
          job: job,
          applicant: applicant,
          status: data['status'],
          appliedAt: (data['appliedAt'] as Timestamp).toDate(),
          jobRef: data['jobRef'],
        ));
      }
      return applications;
    });
  }

  Stream<List<AppliedJob>> getAppliedJobsForSeeker() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return const Stream.empty();

    return _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('appliedJobs')
        .orderBy('appliedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final jobs = <AppliedJob>[];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final job = await _resolveJob(data['jobRef']);
        final provider = await _resolveUser(data['providerRef']);
        jobs.add(AppliedJob(
          id: doc.id,
          job: job,
          provider: provider,
          status: data['status'],
          appliedAt: (data['appliedAt'] as Timestamp).toDate(),
          applicationId: data['applicationId'],
        ));
      }
      return jobs;
    });
  }

  Stream<List<AppliedJob>> getOngoingJobsForSeeker() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return const Stream.empty();

    return _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('appliedJobs')
        .where('status', whereIn: ['ACCEPTED', 'COMPLETED'])
        .orderBy('appliedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {

      print('Fetched ${snapshot.docs.length} ongoing jobs');
      print('Current UID: ${_auth.currentUser?.uid}');


      final jobs = <AppliedJob>[];

      print('Fetched ${snapshot.docs.length} docs');

      for (var doc in snapshot.docs) {
        print('Doc ID: ${doc.id}');
        print('Data: ${doc.data()}');
      }


      for (var doc in snapshot.docs) {
        final data = doc.data();

        // Check if jobRef exists or if job is embedded
        Map<String, dynamic> job;
        if (data.containsKey('jobRef') && data['jobRef'] != null) {
          job = await _resolveJob(data['jobRef']);
        } else if (data.containsKey('job')) {
          job = Map<String, dynamic>.from(data['job']);
        } else {
          continue; // Skip if no job data
        }

        Map<String, dynamic> provider;
        provider = data.containsKey('providerRef')
            ? await _resolveUser(data['providerRef'])
            : {};

        jobs.add(AppliedJob(
          id: doc.id,
          job: job,
          provider: provider,
          status: data['status'],
          appliedAt: (data['appliedAt'] as Timestamp).toDate(),
          applicationId: data['applicationId'],
        ));
      }

      return jobs;
    });
  }


  Stream<List<AppliedJob>> getPaidJobsForSeeker() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return const Stream.empty();

    return _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('appliedJobs')
        .where('status', isEqualTo: 'PAID')
        .orderBy('appliedAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final jobs = <AppliedJob>[];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final job = await _resolveJob(data['jobRef']);
        final provider = await _resolveUser(data['providerRef']);
        jobs.add(AppliedJob(
          id: doc.id,
          job: job,
          provider: provider,
          status: data['status'],
          appliedAt: (data['appliedAt'] as Timestamp).toDate(),
          applicationId: data['applicationId'],
        ));
      }
      return jobs;
    });
  }

  Future<Map<String, dynamic>> _resolveJob(DocumentReference? ref) async {
    if (ref == null) return {};
    final doc = await ref.get();
    return doc.exists ? doc.data() as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> _resolveUser(DocumentReference? ref) async {
    if (ref == null) return {};
    final doc = await ref.get();
    return doc.exists ? doc.data() as Map<String, dynamic> : {};
  }


  Future<bool> updateApplicationStatus({
    required String applicationId,
    required String status,
    required jobId,
  }) async {
    try {
      final batch = _firestore.batch();
      final currentUser = _auth.currentUser!;

      // Reference to the application document in the provider's applications subcollection
      final applicationRef = _firestore
          .collection('users')
          .doc(currentUser.uid) // currentUser is the provider
          .collection('applications')
          .doc(applicationId);

      // Get the application document to access applicantRef and jobRef
      final application = await applicationRef.get();

      if (!application.exists) {
        print('Application document not found.');
        return false; // Application document doesn't exist
      }

      final postJobsRef = _firestore
          .collection('users')
          .doc(currentUser.uid) // currentUser is the provider
          .collection('postJobs')
          .doc(jobId);

      final postJobDoc = await postJobsRef.get();

      if (postJobDoc.exists) {
        // Document exists, proceed with the update
        if (status == 'ACCEPTED') {
          batch.update(postJobsRef, {'status': status});
        }
      } else {
        // Document does not exist, handle the case
        print('Warning: Job document not found at ${postJobsRef.path}. Skipping update.');
        // You might want to add logic here to inform the user or handle the application differently
      }

      final data = application.data()!;
      final applicantRef = data['applicantRef'] as DocumentReference;
      final jobRef = data['jobRef'] as DocumentReference; // Get jobRef from the application document

      // Reference to the seeker's appliedJobs document
      final seekerAppliedJobRef = _firestore
          .collection('users')
          .doc(applicantRef.id) // applicantRef.id is the seeker's user ID
          .collection('appliedJobs')
          .doc(jobRef.id);

      if (status == 'REJECTED') {
        // Update status in seeker's appliedJobs to show rejection
        batch.update(seekerAppliedJobRef, {'status': 'REJECTED'});
        // Optionally, you might want to delete the application from the provider's applications
        batch.delete(applicationRef);
      } else if (status == 'ACCEPTED') {
        // Update status in seeker's appliedJobs to show acceptance
        batch.update(seekerAppliedJobRef, {'status': 'ACCEPTED'});

        // Add to provider's hiredApplicants subcollection
        final hiredJobRef = _firestore
            .collection('users')
            .doc(currentUser.uid) // currentUser is the provider
            .collection('hiredJobs')
            .doc(jobRef.id); // Use job's ID as the document ID for easy lookup

        // Fetch the applicant and job data to store in hiredApplicants
        final applicantDoc = await applicantRef.get();
        final jobDoc = await jobRef.get();

        if (!applicantDoc.exists) {
          print('Applicant document not found.');
          return false; // Applicant document doesn't exist
        }

        if (!jobDoc.exists) {
          print('Job document not found.');
          return false; // Job document doesn't exist
        }

        final applicantData = applicantDoc.data()!;
        final jobData = jobDoc.data()!;

        // await _firestore
        //     .collection('users')
        //     .doc(currentUser.uid)
        //     .collection('hiredJobs')
        //     .add({
        //   'jobRef': jobRef,
        //   'applicantId': applicantRef.id, // Store the applicant's ID
        //   'applicantRef': applicantRef,
        //   'applicantData': applicantData,
        //   'status': 'HIRED',
        //   'appliedAt': FieldValue.serverTimestamp(),
        // });

        batch.set(hiredJobRef, {
          'jobRef': jobRef, // Store reference to the job
          'applicantRef': applicantRef, // Store reference to the applicant
          'jobData': jobData, // Store the job data directly
          'applicantData': applicantData, // Store the applicant data directly
          'status': 'HIRED', // Set status to HIRED in this subcollection
          'hiredAt': FieldValue.serverTimestamp(),
        });

        // Delete the application from the provider's applications after acceptance
        batch.delete(applicationRef);

      } else {
        // Handle other statuses if needed (e.g., PENDING - though not typically updated by provider)
        // For now, we'll just update the status in the seeker's appliedJobs
        batch.update(seekerAppliedJobRef, {'status': status});
      }

      await batch.commit();
      return true;
    } catch (e) {
      print('Error updating application status: $e');
      return false;
    }
  }
  Future<void> updateHiredJobStatus(String jobId, String providerId, String seekerId) async {
    await FirebaseFirestore.instance.collection('users').doc(providerId).collection('hiredJobs').doc(jobId).update({
      'status': 'COMPLETED',
      'completed_at': FieldValue.serverTimestamp(),
    });
    await FirebaseFirestore.instance.collection('users').doc(seekerId).collection('appliedJobs').doc(jobId).update({
      'status': 'COMPLETED',
      'completed_at': FieldValue.serverTimestamp(),
    });
  }
  Future<void> updatePaidJobStatus(String jobId, String providerId, String seekerId) async {
    await FirebaseFirestore.instance.collection('users').doc(providerId).collection('hiredJobs').doc(jobId).update({
      'status': 'PAID',
      'paid_at': FieldValue.serverTimestamp(),
    });
    await FirebaseFirestore.instance.collection('users').doc(seekerId).collection('appliedJobs').doc(jobId).update({
      'status': 'PAID',
      'paid_at': FieldValue.serverTimestamp(),
    });
  }
}

class Application {
  final String id;
  final Map<String, dynamic> job;
  final Map<String, dynamic> applicant;
  final String status;
  final DateTime appliedAt;
  final DocumentReference jobRef;

  Application({
    required this.id,
    required this.job,
    required this.applicant,
    required this.status,
    required this.appliedAt,
    required this.jobRef,
  });
}

class AppliedJob {
  final String id;
  final Map<String, dynamic> job;
  final Map<String, dynamic> provider;
  final String status;
  final DateTime appliedAt;
  final String applicationId;

  AppliedJob({
    required this.id,
    required this.job,
    required this.provider,
    required this.status,
    required this.appliedAt,
    required this.applicationId,
  });
}