import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/models/business_story.dart';
import 'package:nelo/services/tus_uploader.dart';

sealed class StoriesEvent extends Equatable {
  const StoriesEvent();

  @override
  List<Object?> get props => [];
}

class StoriesRequested extends StoriesEvent {
  const StoriesRequested({this.silent = false});

  final bool silent;

  @override
  List<Object?> get props => [silent];
}

/// Post a story. Video goes straight to Bunny; an image is proxied.
class StoryPosted extends StoriesEvent {
  const StoryPosted({
    required this.file,
    required this.isVideo,
    required this.planTier,
    this.caption,
  });

  final File file;
  final bool isVideo;

  /// free | pro | max — decides how long the story lives.
  final String planTier;

  final String? caption;

  @override
  List<Object?> get props => [file.path, isVideo, planTier, caption];
}

class StoryDeleted extends StoriesEvent {
  const StoryDeleted(this.storyId);

  final int storyId;

  @override
  List<Object?> get props => [storyId];
}

class StoriesMessageCleared extends StoriesEvent {
  const StoriesMessageCleared();
}

enum StoriesStatus { initial, loading, ready, failed }

class StoriesState extends Equatable {
  const StoriesState({
    this.status = StoriesStatus.initial,
    this.stories = const [],
    this.isUploading = false,
    this.progress = 0,
    this.message,
    this.posted = false,
  });

  final StoriesStatus status;
  final List<BusinessStory> stories;

  final bool isUploading;

  /// 0..1. Shown because a forty-megabyte video on a slow connection needs to
  /// look like it is doing something, or people kill the app halfway.
  final double progress;

  final String? message;

  /// The last post landed. Distinct from "live" — it still has to encode and
  /// pass moderation, and the screen says so rather than implying otherwise.
  final bool posted;

  List<BusinessStory> get live =>
      stories.where((story) => story.isLive).toList(growable: false);

  bool get isLoading => status == StoriesStatus.loading;

  bool get hasLoaded => status == StoriesStatus.ready;

  StoriesState copyWith({
    StoriesStatus? status,
    List<BusinessStory>? stories,
    bool? isUploading,
    double? progress,
    String? message,
    bool? posted,
  }) =>
      StoriesState(
        status: status ?? this.status,
        stories: stories ?? this.stories,
        isUploading: isUploading ?? this.isUploading,
        progress: progress ?? this.progress,
        message: message,
        posted: posted ?? false,
      );

  @override
  List<Object?> get props =>
      [status, stories, isUploading, progress, message, posted];
}

/// The merchant's stories.
///
/// A story is not live when the upload finishes. Video has to encode, and
/// every story — video or image — waits for moderation before it reaches a
/// customer's feed. The bloc keeps those states distinct rather than
/// collapsing them into "posted", because a merchant who believes a story is
/// running when it is queued will draw the wrong conclusion from their reach.
class StoriesBloc extends Bloc<StoriesEvent, StoriesState> {
  StoriesBloc({
    required BusinessRepository business,
    required TusUploader uploader,
  })  : _business = business,
        _uploader = uploader,
        super(const StoriesState()) {
    on<StoriesRequested>(_onRequested);
    on<StoryPosted>(_onPosted);
    on<StoryDeleted>(_onDeleted);
    on<StoriesMessageCleared>((_, emit) => emit(state.copyWith()));
  }

  final BusinessRepository _business;
  final TusUploader _uploader;

  Future<void> _onRequested(
    StoriesRequested event,
    Emitter<StoriesState> emit,
  ) async {
    if (!event.silent) emit(state.copyWith(status: StoriesStatus.loading));

    try {
      emit(state.copyWith(
        status: StoriesStatus.ready,
        stories: await _business.stories(),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: state.hasLoaded ? StoriesStatus.ready : StoriesStatus.failed,
        message: friendlyError(error),
      ));
    }
  }

  Future<void> _onPosted(StoryPosted event, Emitter<StoriesState> emit) async {
    emit(state.copyWith(isUploading: true, progress: 0));

    try {
      if (event.isVideo) {
        final intent = await _business.createUploadIntent(
          planTier: event.planTier,
          caption: event.caption,
        );

        await _uploader.upload(
          file: event.file,
          intent: intent.upload,
          caption: event.caption,
          onProgress: (progress) => emit(state.copyWith(progress: progress)),
        );
      } else {
        await _business.uploadImageStory(
          image: event.file,
          planTier: event.planTier,
          caption: event.caption,
          onProgress: (sent, total) => emit(
            state.copyWith(progress: total == 0 ? 0 : sent / total),
          ),
        );
      }

      emit(state.copyWith(isUploading: false, progress: 1, posted: true));

      add(const StoriesRequested(silent: true));
    } on UploadException catch (error) {
      // Already written for a person by the uploader, and more specific than
      // anything a generic mapper could say — it knows whether the window
      // expired or the connection dropped.
      emit(state.copyWith(
        isUploading: false,
        progress: 0,
        message: error.message,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        isUploading: false,
        progress: 0,
        message: switch (error) {
          ForbiddenException() =>
            'Your plan does not include that story length.',
          NetworkException() => 'No connection. Nothing was posted.',
          _ => friendlyError(error),
        },
      ));
    }
  }

  Future<void> _onDeleted(
    StoryDeleted event,
    Emitter<StoriesState> emit,
  ) async {
    try {
      await _business.deleteStory(event.storyId);

      emit(state.copyWith(
        stories: state.stories
            .where((story) => story.id != event.storyId)
            .toList(growable: false),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(message: friendlyError(error)));
      add(const StoriesRequested(silent: true));
    }
  }
}
