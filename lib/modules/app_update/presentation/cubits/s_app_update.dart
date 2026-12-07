import 'package:equatable/equatable.dart';
import 'package:quran/modules/app_update/domain/entities/e_app_update.dart';

class SAppUpdate extends Equatable {
  const SAppUpdate({this.blockingUpdate});

  /// The update the app is waiting on. While set, the force-update screen
  /// covers the whole app; null means the app is usable.
  final EAppUpdate? blockingUpdate;

  @override
  List<Object?> get props => [blockingUpdate];
}
