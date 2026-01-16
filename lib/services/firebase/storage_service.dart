import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Storage service provider
final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(FirebaseStorage.instance);
});

/// Firebase Storage service
class StorageService {
  final FirebaseStorage _storage;
  final _uuid = const Uuid();

  StorageService(this._storage);

  /// Upload profile photo
  Future<String> uploadProfilePhoto(String uid, File file) async {
    final ext = file.path.split('.').last;
    final fileName = '${_uuid.v4()}.$ext';
    final ref = _storage.ref('users/$uid/profile/$fileName');

    final metadata = SettableMetadata(
      contentType: 'image/$ext',
      customMetadata: {
        'uploadedAt': DateTime.now().toIso8601String(),
      },
    );

    await ref.putFile(file, metadata);
    return await ref.getDownloadURL();
  }

  /// Upload chat image
  Future<String> uploadChatImage(String matchId, File file) async {
    final ext = file.path.split('.').last;
    final fileName = '${_uuid.v4()}.$ext';
    final ref = _storage.ref('chats/$matchId/images/$fileName');

    final metadata = SettableMetadata(
      contentType: 'image/$ext',
    );

    await ref.putFile(file, metadata);
    return await ref.getDownloadURL();
  }

  /// Delete file by URL
  Future<void> deleteFile(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      // File may not exist, ignore error
    }
  }

  /// Get download URL
  Future<String> getDownloadUrl(String path) async {
    final ref = _storage.ref(path);
    return await ref.getDownloadURL();
  }

  /// Upload with progress
  Stream<TaskSnapshot> uploadWithProgress(String path, File file) {
    final ref = _storage.ref(path);
    return ref.putFile(file).snapshotEvents;
  }
}
