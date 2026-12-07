import 'package:dartz/dartz.dart';
import 'package:quran/core/errors/failure.dart';
import 'package:quran/modules/app_update/domain/entities/e_app_update.dart';
import 'package:quran/modules/app_update/domain/repos/r_app_update.dart';

class UCCheckAppUpdate {
  UCCheckAppUpdate(this._repo);
  final RAppUpdate _repo;

  Future<Either<Failure, EAppUpdate>> call() => _repo.checkForUpdate();
}
