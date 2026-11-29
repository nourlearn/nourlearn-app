import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/admin_state.dart';
import 'app/app.dart';
import 'app/app_check.dart';
import 'app/device_state.dart';
import 'app/assessment_state.dart';
import 'app/backend.dart';
import 'app/billing_state.dart';
import 'app/brain_notes_state.dart';
import 'app/learning.dart';
import 'app/session.dart';
import 'app/exams_state.dart';
import 'app/studio_state.dart';
import 'app/support_state.dart';
import 'app/team_state.dart';
import 'app/tutor_state.dart';
import 'data/firebase/firebase_auth_repository.dart';
import 'data/tutor/server_tutor_repository.dart';
import 'data/firebase/firestore_assessment.dart';
import 'data/firebase/firestore_billing.dart';
import 'data/firebase/firestore_content.dart';
import 'data/firebase/firestore_devices.dart';
import 'data/firebase/firestore_roles.dart';
import 'data/firebase/firestore_staff.dart';
import 'data/firebase/firestore_studio.dart';
import 'data/firebase/firestore_support.dart';
import 'data/studio/brain_notes.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDemoBackend) {
    runApp(const ProviderScope(child: NoorApp()));
    return;
  }

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await startAppCheck();
  final auth = FirebaseAuthRepository();
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      profileRepositoryProvider.overrideWithValue(FirestoreProfileRepository()),
      studentsDirectoryProvider.overrideWithValue(FirestoreStudentsDirectory()),
      deviceRegistryProvider.overrideWithValue(FirestoreDeviceRegistry()),
      deviceIdStoreProvider.overrideWithValue(PrefsDeviceIdStore()),
      brainNotesRepositoryProvider.overrideWithValue(FirestoreBrainNotes()),
      contentRepositoryProvider.overrideWithValue(FirestoreContentRepository()),
      rolesSourceProvider.overrideWithValue(FirestoreRoles()),
      studioRepositoryProvider.overrideWithValue(FirestoreStudioRepository()),
      examRepositoryProvider.overrideWithValue(FirestoreExamRepository()),
      teamRepositoryProvider.overrideWithValue(FirestoreTeamRepository()),
      billingRepositoryProvider.overrideWithValue(FirestoreBillingRepository()),
      supportRepositoryProvider.overrideWithValue(FirestoreSupportRepository()),
      brainRepositoryProvider.overrideWithValue(FirestoreBrainRepository()),
      auditRepositoryProvider.overrideWithValue(FirestoreAuditRepository()),
      assessmentRepositoryProvider.overrideWithValue(FirestoreAssessmentRepository()),
      studentRecordsProvider.overrideWithValue(FirestoreStudentRecords()),
      // The real tutor on the platform's server (guide v1.14), found through
      // config/server; until then it tells the student it is coming soon.
      tutorRepositoryProvider.overrideWithValue(ServerTutorRepository(
        serverUrl: () async =>
            (await FirebaseFirestore.instance.collection('config').doc('server').get()).data()?['url'] as String?,
        idToken: () async => FirebaseAuth.instance.currentUser?.getIdToken(),
      )),
    ],
  );

  // Signed in last time? Wait briefly for Firebase to restore the account.
  try {
    await FirebaseAuth.instance.authStateChanges().first.timeout(const Duration(seconds: 6));
  } on TimeoutException {
    // Carry on signed out; the student can sign in again.
  }
  final user = auth.currentUser;
  if (user != null) await container.read(sessionProvider.notifier).restore(user);

  runApp(UncontrolledProviderScope(container: container, child: const NoorApp()));
}
