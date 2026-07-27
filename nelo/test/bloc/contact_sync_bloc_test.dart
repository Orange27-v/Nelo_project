import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/logic/blocs/user/contact_sync/contact_sync_bloc.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ContactSyncBloc', () {
    late ContactSyncBloc bloc;

    setUp(() {
      bloc = ContactSyncBloc();
    });

    tearDown(() {
      bloc.close();
    });

    test('initial state is ContactSyncInitial', () {
      expect(bloc.state, const ContactSyncInitial());
    });

    test('ResetContactSync emits ContactSyncInitial', () async {
      bloc.add(const ResetContactSync());
      await expectLater(
        bloc.stream,
        emits(const ContactSyncInitial()),
      );
    });
  });
}
