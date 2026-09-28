import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';

/// A resumable upload that did not finish.
class UploadException implements Exception {
  const UploadException(this.message, {this.isRetryable = true});

  final String message;

  /// Whether trying again could plausibly work. A dropped connection can;
  /// a rejected signature cannot, and offering "retry" for the second wastes
  /// somebody's data allowance.
  final bool isRetryable;

  @override
  String toString() => 'UploadException($message)';
}

/// Resumable upload, straight to Bunny.
///
/// TUS rather than a multipart POST for one reason: a forty-megabyte video on
/// a Nigerian mobile connection will be interrupted, and starting again from
/// zero each time means the upload never completes at all. TUS uploads in
/// chunks and resumes from wherever it stopped.
///
/// The file never passes through our own server. The signature the backend
/// issued is scoped to one video for a few minutes, so there is nothing here
/// worth stealing and nothing our PHP workers have to hold in memory.
class TusUploader {
  TusUploader({Dio? client}) : _client = client ?? Dio();

  final Dio _client;

  /// 5 MB. Small enough that a drop loses little, large enough that the
  /// per-chunk overhead stays negligible on a slow link.
  static const _chunkSize = 5 * 1024 * 1024;

  /// How many times a single chunk may be retried before giving up. Beyond
  /// this it is not a blip, it is a broken connection, and continuing would
  /// burn data for nothing.
  static const _maxAttemptsPerChunk = 3;

  /// Upload [file] using the intent the backend issued.
  ///
  /// [onProgress] receives 0..1. Throws [UploadException] on failure — never
  /// returns quietly, because a story that silently did not upload is one a
  /// merchant thinks they posted.
  Future<void> upload({
    required File file,
    required Map<String, dynamic> intent,
    void Function(double progress)? onProgress,
    String? caption,
  }) async {
    final length = await file.length();
    final uploadUrl = intent['upload_url'] as String?;

    final String location;
    final Map<String, String> headers;

    if (uploadUrl != null && uploadUrl.isNotEmpty) {
      // Cloudflare Direct Creator Upload — direct one-time TUS location
      location = uploadUrl;
      headers = const {};
    } else {
      // Bunny Stream Direct Upload
      final endpoint = intent['tus_endpoint'] as String?;
      final videoId = intent['video_id'] as String?;
      final libraryId = intent['library_id']?.toString();
      final signature = intent['signature'] as String?;
      final expiry = intent['expires_at'];

      if (endpoint == null ||
          videoId == null ||
          libraryId == null ||
          signature == null ||
          expiry == null) {
        throw const UploadException(
          'The upload could not be started. Try again.',
          isRetryable: false,
        );
      }

      headers = <String, String>{
        'AuthorizationSignature': signature,
        'AuthorizationExpire': expiry.toString(),
        'VideoId': videoId,
        'LibraryId': libraryId,
      };

      location = await _create(
        endpoint: endpoint,
        headers: headers,
        length: length,
        title: caption,
      );
    }

    var offset = 0;

    final handle = await file.open();

    try {
      while (offset < length) {
        final size = math.min(_chunkSize, length - offset);

        await handle.setPosition(offset);
        final chunk = await handle.read(size);

        offset = await _patch(
          location: location,
          headers: headers,
          offset: offset,
          chunk: chunk,
        );

        onProgress?.call(offset / length);
      }
    } finally {
      await handle.close();
    }
  }

  /// Reserve the upload and get the URL the chunks go to.
  Future<String> _create({
    required String endpoint,
    required Map<String, String> headers,
    required int length,
    String? title,
  }) async {
    try {
      final response = await _client.post<void>(
        endpoint,
        options: Options(
          headers: {
            ...headers,
            'Tus-Resumable': '1.0.0',
            'Upload-Length': '$length',
            if (title != null && title.isNotEmpty)
              'Upload-Metadata': 'filetype ${base64.encode(utf8.encode(
                'video/mp4',
              ))},title ${base64.encode(utf8.encode(title))}',
          },
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      if (response.statusCode != 201) {
        throw UploadException(
          _readable(response.statusCode),
          isRetryable: response.statusCode != 401 && response.statusCode != 403,
        );
      }

      final location = response.headers.value('location');

      if (location == null) {
        throw const UploadException('The upload could not be started.');
      }

      // Bunny returns a path; resolve it against the endpoint so a relative
      // Location works the same as an absolute one.
      return Uri.parse(endpoint).resolve(location).toString();
    } on DioException catch (error) {
      throw UploadException(_fromDio(error));
    }
  }

  /// Send one chunk, and return the server's authoritative new offset.
  ///
  /// The offset comes from the response rather than from our own arithmetic:
  /// if the server accepted less than we sent, continuing from where we think
  /// we are would corrupt the file.
  Future<int> _patch({
    required String location,
    required Map<String, String> headers,
    required int offset,
    required List<int> chunk,
  }) async {
    for (var attempt = 1; attempt <= _maxAttemptsPerChunk; attempt++) {
      try {
        final response = await _client.patch<void>(
          location,
          data: Stream.fromIterable([chunk]),
          options: Options(
            headers: {
              ...headers,
              'Tus-Resumable': '1.0.0',
              'Upload-Offset': '$offset',
              'Content-Type': 'application/offset+octet-stream',
              'Content-Length': '${chunk.length}',
            },
            validateStatus: (status) => status != null && status < 500,
          ),
        );

        if (response.statusCode == 204) {
          return int.tryParse(response.headers.value('upload-offset') ?? '') ??
              offset + chunk.length;
        }

        // A signature that has expired or been rejected will not start
        // working on the next attempt.
        if (response.statusCode == 401 || response.statusCode == 403) {
          throw UploadException(
            _readable(response.statusCode),
            isRetryable: false,
          );
        }

        if (attempt == _maxAttemptsPerChunk) {
          throw UploadException(_readable(response.statusCode));
        }
      } on DioException catch (error) {
        if (attempt == _maxAttemptsPerChunk) {
          throw UploadException(_fromDio(error));
        }
      }

      // Back off between attempts rather than hammering a link that is
      // already struggling.
      await Future<void>.delayed(Duration(seconds: attempt));
    }

    throw const UploadException('The upload stopped partway.');
  }

  static String _fromDio(DioException error) => switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          'The upload timed out. Try again on a stronger connection.',
        DioExceptionType.connectionError =>
          'The connection dropped. Try again when you have signal.',
        _ => 'The upload did not finish. Try again.',
      };

  static String _readable(int? status) => switch (status) {
        401 || 403 =>
          'The upload window expired. Start the upload again.',
        413 => 'That video is too large.',
        _ => 'The upload did not finish. Try again.',
      };
}
