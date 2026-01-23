// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fics_dao.dart';

// ignore_for_file: type=lint
mixin _$FicsDaoMixin on DatabaseAccessor<Database> {
  $FicsTable get fics => attachedDatabase.fics;
  FicsDaoManager get managers => FicsDaoManager(this);
}

class FicsDaoManager {
  final _$FicsDaoMixin _db;
  FicsDaoManager(this._db);
  $$FicsTableTableManager get fics =>
      $$FicsTableTableManager(_db.attachedDatabase, _db.fics);
}
