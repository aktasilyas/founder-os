// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class Users extends Table with TableInfo<Users, UserRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Users(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(Users.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'users';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: Users.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  Users createAlias(String alias) {
    return Users(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMillisConverter();
  @override
  bool get dontWriteConstraints => true;
}

class UserRow extends DataClass implements Insertable<UserRow> {
  final String id;
  final String name;
  final DateTime createdAt;
  const UserRow({
    required this.id,
    required this.name,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['created_at'] = Variable<int>(
        Users.$convertercreatedAt.toSql(createdAt),
      );
    }
    return map;
  }

  UsersCompanion toCompanion(bool nullToAbsent) {
    return UsersCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
    );
  }

  factory UserRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'created_at': serializer.toJson<DateTime>(createdAt),
    };
  }

  UserRow copyWith({String? id, String? name, DateTime? createdAt}) => UserRow(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
  );
  UserRow copyWithCompanion(UsersCompanion data) {
    return UserRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class UsersCompanion extends UpdateCompanion<UserRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const UsersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsersCompanion.insert({
    required String id,
    required String name,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<UserRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return UsersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        Users.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Ideas extends Table with TableInfo<Ideas, IdeaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Ideas(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _pitchMeta = const VerificationMeta('pitch');
  late final GeneratedColumn<String> pitch = GeneratedColumn<String>(
    'pitch',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _importanceMeta = const VerificationMeta(
    'importance',
  );
  late final GeneratedColumn<int> importance = GeneratedColumn<int>(
    'importance',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'pool\'',
    defaultValue: const CustomExpression('\'pool\''),
  );
  late final GeneratedColumnWithTypeConverter<DateTime?, int> revisitAt =
      GeneratedColumn<int>(
        'revisit_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        $customConstraints: '',
      ).withConverter<DateTime?>(Ideas.$converterrevisitAtn);
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(Ideas.$convertercreatedAt);
  late final GeneratedColumnWithTypeConverter<DateTime, int> pooledAt =
      GeneratedColumn<int>(
        'pooled_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(Ideas.$converterpooledAt);
  late final GeneratedColumnWithTypeConverter<DateTime?, int>
  researchStartedAt = GeneratedColumn<int>(
    'research_started_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  ).withConverter<DateTime?>(Ideas.$converterresearchStartedAtn);
  late final GeneratedColumnWithTypeConverter<DateTime?, int> decidedAt =
      GeneratedColumn<int>(
        'decided_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        $customConstraints: '',
      ).withConverter<DateTime?>(Ideas.$converterdecidedAtn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    title,
    pitch,
    importance,
    status,
    revisitAt,
    projectId,
    createdAt,
    pooledAt,
    researchStartedAt,
    decidedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ideas';
  @override
  VerificationContext validateIntegrity(
    Insertable<IdeaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('pitch')) {
      context.handle(
        _pitchMeta,
        pitch.isAcceptableOrUnknown(data['pitch']!, _pitchMeta),
      );
    }
    if (data.containsKey('importance')) {
      context.handle(
        _importanceMeta,
        importance.isAcceptableOrUnknown(data['importance']!, _importanceMeta),
      );
    } else if (isInserting) {
      context.missing(_importanceMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IdeaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IdeaRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      pitch: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pitch'],
      )!,
      importance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}importance'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      revisitAt: Ideas.$converterrevisitAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}revisit_at'],
        ),
      ),
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      ),
      createdAt: Ideas.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      pooledAt: Ideas.$converterpooledAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}pooled_at'],
        )!,
      ),
      researchStartedAt: Ideas.$converterresearchStartedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}research_started_at'],
        ),
      ),
      decidedAt: Ideas.$converterdecidedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}decided_at'],
        ),
      ),
    );
  }

  @override
  Ideas createAlias(String alias) {
    return Ideas(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterrevisitAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime?, int?> $converterrevisitAtn =
      NullAwareTypeConverter.wrap($converterrevisitAt);
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterpooledAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterresearchStartedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime?, int?> $converterresearchStartedAtn =
      NullAwareTypeConverter.wrap($converterresearchStartedAt);
  static TypeConverter<DateTime, int> $converterdecidedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime?, int?> $converterdecidedAtn =
      NullAwareTypeConverter.wrap($converterdecidedAt);
  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(owner_id)REFERENCES users(id)',
    'CONSTRAINT ideas_title_len CHECK(length(trim(title)) BETWEEN 1 AND 120)',
    'CONSTRAINT ideas_importance CHECK(importance BETWEEN 1 AND 3)',
    'CONSTRAINT ideas_status CHECK(status IN (\'pool\', \'researching\', \'go\', \'no_go\', \'parked\'))',
    'CONSTRAINT ideas_decided_at CHECK((status IN (\'go\', \'no_go\', \'parked\'))=(decided_at IS NOT NULL))',
    'CONSTRAINT ideas_research_started CHECK(status <> \'researching\' OR research_started_at IS NOT NULL)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class IdeaRow extends DataClass implements Insertable<IdeaRow> {
  final String id;
  final String ownerId;
  final String title;
  final String pitch;
  final int importance;
  final String status;
  final DateTime? revisitAt;
  final String? projectId;
  final DateTime createdAt;
  final DateTime pooledAt;
  final DateTime? researchStartedAt;
  final DateTime? decidedAt;
  const IdeaRow({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.pitch,
    required this.importance,
    required this.status,
    this.revisitAt,
    this.projectId,
    required this.createdAt,
    required this.pooledAt,
    this.researchStartedAt,
    this.decidedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['title'] = Variable<String>(title);
    map['pitch'] = Variable<String>(pitch);
    map['importance'] = Variable<int>(importance);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || revisitAt != null) {
      map['revisit_at'] = Variable<int>(
        Ideas.$converterrevisitAtn.toSql(revisitAt),
      );
    }
    if (!nullToAbsent || projectId != null) {
      map['project_id'] = Variable<String>(projectId);
    }
    {
      map['created_at'] = Variable<int>(
        Ideas.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['pooled_at'] = Variable<int>(
        Ideas.$converterpooledAt.toSql(pooledAt),
      );
    }
    if (!nullToAbsent || researchStartedAt != null) {
      map['research_started_at'] = Variable<int>(
        Ideas.$converterresearchStartedAtn.toSql(researchStartedAt),
      );
    }
    if (!nullToAbsent || decidedAt != null) {
      map['decided_at'] = Variable<int>(
        Ideas.$converterdecidedAtn.toSql(decidedAt),
      );
    }
    return map;
  }

  IdeasCompanion toCompanion(bool nullToAbsent) {
    return IdeasCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      title: Value(title),
      pitch: Value(pitch),
      importance: Value(importance),
      status: Value(status),
      revisitAt: revisitAt == null && nullToAbsent
          ? const Value.absent()
          : Value(revisitAt),
      projectId: projectId == null && nullToAbsent
          ? const Value.absent()
          : Value(projectId),
      createdAt: Value(createdAt),
      pooledAt: Value(pooledAt),
      researchStartedAt: researchStartedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(researchStartedAt),
      decidedAt: decidedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(decidedAt),
    );
  }

  factory IdeaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IdeaRow(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      title: serializer.fromJson<String>(json['title']),
      pitch: serializer.fromJson<String>(json['pitch']),
      importance: serializer.fromJson<int>(json['importance']),
      status: serializer.fromJson<String>(json['status']),
      revisitAt: serializer.fromJson<DateTime?>(json['revisit_at']),
      projectId: serializer.fromJson<String?>(json['project_id']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
      pooledAt: serializer.fromJson<DateTime>(json['pooled_at']),
      researchStartedAt: serializer.fromJson<DateTime?>(
        json['research_started_at'],
      ),
      decidedAt: serializer.fromJson<DateTime?>(json['decided_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'title': serializer.toJson<String>(title),
      'pitch': serializer.toJson<String>(pitch),
      'importance': serializer.toJson<int>(importance),
      'status': serializer.toJson<String>(status),
      'revisit_at': serializer.toJson<DateTime?>(revisitAt),
      'project_id': serializer.toJson<String?>(projectId),
      'created_at': serializer.toJson<DateTime>(createdAt),
      'pooled_at': serializer.toJson<DateTime>(pooledAt),
      'research_started_at': serializer.toJson<DateTime?>(researchStartedAt),
      'decided_at': serializer.toJson<DateTime?>(decidedAt),
    };
  }

  IdeaRow copyWith({
    String? id,
    String? ownerId,
    String? title,
    String? pitch,
    int? importance,
    String? status,
    Value<DateTime?> revisitAt = const Value.absent(),
    Value<String?> projectId = const Value.absent(),
    DateTime? createdAt,
    DateTime? pooledAt,
    Value<DateTime?> researchStartedAt = const Value.absent(),
    Value<DateTime?> decidedAt = const Value.absent(),
  }) => IdeaRow(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    title: title ?? this.title,
    pitch: pitch ?? this.pitch,
    importance: importance ?? this.importance,
    status: status ?? this.status,
    revisitAt: revisitAt.present ? revisitAt.value : this.revisitAt,
    projectId: projectId.present ? projectId.value : this.projectId,
    createdAt: createdAt ?? this.createdAt,
    pooledAt: pooledAt ?? this.pooledAt,
    researchStartedAt: researchStartedAt.present
        ? researchStartedAt.value
        : this.researchStartedAt,
    decidedAt: decidedAt.present ? decidedAt.value : this.decidedAt,
  );
  IdeaRow copyWithCompanion(IdeasCompanion data) {
    return IdeaRow(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      title: data.title.present ? data.title.value : this.title,
      pitch: data.pitch.present ? data.pitch.value : this.pitch,
      importance: data.importance.present
          ? data.importance.value
          : this.importance,
      status: data.status.present ? data.status.value : this.status,
      revisitAt: data.revisitAt.present ? data.revisitAt.value : this.revisitAt,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      pooledAt: data.pooledAt.present ? data.pooledAt.value : this.pooledAt,
      researchStartedAt: data.researchStartedAt.present
          ? data.researchStartedAt.value
          : this.researchStartedAt,
      decidedAt: data.decidedAt.present ? data.decidedAt.value : this.decidedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IdeaRow(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('pitch: $pitch, ')
          ..write('importance: $importance, ')
          ..write('status: $status, ')
          ..write('revisitAt: $revisitAt, ')
          ..write('projectId: $projectId, ')
          ..write('createdAt: $createdAt, ')
          ..write('pooledAt: $pooledAt, ')
          ..write('researchStartedAt: $researchStartedAt, ')
          ..write('decidedAt: $decidedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    title,
    pitch,
    importance,
    status,
    revisitAt,
    projectId,
    createdAt,
    pooledAt,
    researchStartedAt,
    decidedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IdeaRow &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.title == this.title &&
          other.pitch == this.pitch &&
          other.importance == this.importance &&
          other.status == this.status &&
          other.revisitAt == this.revisitAt &&
          other.projectId == this.projectId &&
          other.createdAt == this.createdAt &&
          other.pooledAt == this.pooledAt &&
          other.researchStartedAt == this.researchStartedAt &&
          other.decidedAt == this.decidedAt);
}

class IdeasCompanion extends UpdateCompanion<IdeaRow> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> title;
  final Value<String> pitch;
  final Value<int> importance;
  final Value<String> status;
  final Value<DateTime?> revisitAt;
  final Value<String?> projectId;
  final Value<DateTime> createdAt;
  final Value<DateTime> pooledAt;
  final Value<DateTime?> researchStartedAt;
  final Value<DateTime?> decidedAt;
  final Value<int> rowid;
  const IdeasCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.title = const Value.absent(),
    this.pitch = const Value.absent(),
    this.importance = const Value.absent(),
    this.status = const Value.absent(),
    this.revisitAt = const Value.absent(),
    this.projectId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.pooledAt = const Value.absent(),
    this.researchStartedAt = const Value.absent(),
    this.decidedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IdeasCompanion.insert({
    required String id,
    required String ownerId,
    required String title,
    this.pitch = const Value.absent(),
    required int importance,
    this.status = const Value.absent(),
    this.revisitAt = const Value.absent(),
    this.projectId = const Value.absent(),
    required DateTime createdAt,
    required DateTime pooledAt,
    this.researchStartedAt = const Value.absent(),
    this.decidedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       title = Value(title),
       importance = Value(importance),
       createdAt = Value(createdAt),
       pooledAt = Value(pooledAt);
  static Insertable<IdeaRow> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? title,
    Expression<String>? pitch,
    Expression<int>? importance,
    Expression<String>? status,
    Expression<int>? revisitAt,
    Expression<String>? projectId,
    Expression<int>? createdAt,
    Expression<int>? pooledAt,
    Expression<int>? researchStartedAt,
    Expression<int>? decidedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (title != null) 'title': title,
      if (pitch != null) 'pitch': pitch,
      if (importance != null) 'importance': importance,
      if (status != null) 'status': status,
      if (revisitAt != null) 'revisit_at': revisitAt,
      if (projectId != null) 'project_id': projectId,
      if (createdAt != null) 'created_at': createdAt,
      if (pooledAt != null) 'pooled_at': pooledAt,
      if (researchStartedAt != null) 'research_started_at': researchStartedAt,
      if (decidedAt != null) 'decided_at': decidedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IdeasCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? title,
    Value<String>? pitch,
    Value<int>? importance,
    Value<String>? status,
    Value<DateTime?>? revisitAt,
    Value<String?>? projectId,
    Value<DateTime>? createdAt,
    Value<DateTime>? pooledAt,
    Value<DateTime?>? researchStartedAt,
    Value<DateTime?>? decidedAt,
    Value<int>? rowid,
  }) {
    return IdeasCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      pitch: pitch ?? this.pitch,
      importance: importance ?? this.importance,
      status: status ?? this.status,
      revisitAt: revisitAt ?? this.revisitAt,
      projectId: projectId ?? this.projectId,
      createdAt: createdAt ?? this.createdAt,
      pooledAt: pooledAt ?? this.pooledAt,
      researchStartedAt: researchStartedAt ?? this.researchStartedAt,
      decidedAt: decidedAt ?? this.decidedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (pitch.present) {
      map['pitch'] = Variable<String>(pitch.value);
    }
    if (importance.present) {
      map['importance'] = Variable<int>(importance.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (revisitAt.present) {
      map['revisit_at'] = Variable<int>(
        Ideas.$converterrevisitAtn.toSql(revisitAt.value),
      );
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        Ideas.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (pooledAt.present) {
      map['pooled_at'] = Variable<int>(
        Ideas.$converterpooledAt.toSql(pooledAt.value),
      );
    }
    if (researchStartedAt.present) {
      map['research_started_at'] = Variable<int>(
        Ideas.$converterresearchStartedAtn.toSql(researchStartedAt.value),
      );
    }
    if (decidedAt.present) {
      map['decided_at'] = Variable<int>(
        Ideas.$converterdecidedAtn.toSql(decidedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IdeasCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('pitch: $pitch, ')
          ..write('importance: $importance, ')
          ..write('status: $status, ')
          ..write('revisitAt: $revisitAt, ')
          ..write('projectId: $projectId, ')
          ..write('createdAt: $createdAt, ')
          ..write('pooledAt: $pooledAt, ')
          ..write('researchStartedAt: $researchStartedAt, ')
          ..write('decidedAt: $decidedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Decisions extends Table with TableInfo<Decisions, DecisionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Decisions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ideaIdMeta = const VerificationMeta('ideaId');
  late final GeneratedColumn<String> ideaId = GeneratedColumn<String>(
    'idea_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _questionMeta = const VerificationMeta(
    'question',
  );
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _choiceMeta = const VerificationMeta('choice');
  late final GeneratedColumn<String> choice = GeneratedColumn<String>(
    'choice',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _rationaleMeta = const VerificationMeta(
    'rationale',
  );
  late final GeneratedColumn<String> rationale = GeneratedColumn<String>(
    'rationale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _alternativesMeta = const VerificationMeta(
    'alternatives',
  );
  late final GeneratedColumn<String> alternatives = GeneratedColumn<String>(
    'alternatives',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'accepted\'',
    defaultValue: const CustomExpression('\'accepted\''),
  );
  static const VerificationMeta _supersededByMeta = const VerificationMeta(
    'supersededBy',
  );
  late final GeneratedColumn<String> supersededBy = GeneratedColumn<String>(
    'superseded_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  late final GeneratedColumnWithTypeConverter<DateTime, int> decidedAt =
      GeneratedColumn<int>(
        'decided_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(Decisions.$converterdecidedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    ideaId,
    projectId,
    category,
    question,
    choice,
    rationale,
    alternatives,
    status,
    supersededBy,
    decidedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<DecisionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('idea_id')) {
      context.handle(
        _ideaIdMeta,
        ideaId.isAcceptableOrUnknown(data['idea_id']!, _ideaIdMeta),
      );
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('question')) {
      context.handle(
        _questionMeta,
        question.isAcceptableOrUnknown(data['question']!, _questionMeta),
      );
    } else if (isInserting) {
      context.missing(_questionMeta);
    }
    if (data.containsKey('choice')) {
      context.handle(
        _choiceMeta,
        choice.isAcceptableOrUnknown(data['choice']!, _choiceMeta),
      );
    } else if (isInserting) {
      context.missing(_choiceMeta);
    }
    if (data.containsKey('rationale')) {
      context.handle(
        _rationaleMeta,
        rationale.isAcceptableOrUnknown(data['rationale']!, _rationaleMeta),
      );
    } else if (isInserting) {
      context.missing(_rationaleMeta);
    }
    if (data.containsKey('alternatives')) {
      context.handle(
        _alternativesMeta,
        alternatives.isAcceptableOrUnknown(
          data['alternatives']!,
          _alternativesMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('superseded_by')) {
      context.handle(
        _supersededByMeta,
        supersededBy.isAcceptableOrUnknown(
          data['superseded_by']!,
          _supersededByMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DecisionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecisionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      ideaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idea_id'],
      ),
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      question: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question'],
      )!,
      choice: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}choice'],
      )!,
      rationale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rationale'],
      )!,
      alternatives: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alternatives'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      supersededBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}superseded_by'],
      ),
      decidedAt: Decisions.$converterdecidedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}decided_at'],
        )!,
      ),
    );
  }

  @override
  Decisions createAlias(String alias) {
    return Decisions(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterdecidedAt =
      const UtcMillisConverter();
  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(owner_id)REFERENCES users(id)',
    'FOREIGN KEY(idea_id)REFERENCES ideas(id)',
    'FOREIGN KEY(superseded_by)REFERENCES decisions(id)',
    'CONSTRAINT decisions_category CHECK(category IN (\'idea\', \'product\', \'scope\', \'tech\', \'tool\', \'pricing\', \'other\'))',
    'CONSTRAINT decisions_status CHECK(status IN (\'accepted\', \'superseded\'))',
    'CONSTRAINT decisions_rationale CHECK(length(trim(rationale)) > 0)',
    'CONSTRAINT decisions_superseded CHECK((status = \'superseded\')=(superseded_by IS NOT NULL))',
    'CONSTRAINT decisions_target CHECK(idea_id IS NOT NULL OR project_id IS NOT NULL)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class DecisionRow extends DataClass implements Insertable<DecisionRow> {
  final String id;
  final String ownerId;
  final String? ideaId;
  final String? projectId;
  final String category;
  final String question;
  final String choice;
  final String rationale;
  final String alternatives;
  final String status;
  final String? supersededBy;
  final DateTime decidedAt;
  const DecisionRow({
    required this.id,
    required this.ownerId,
    this.ideaId,
    this.projectId,
    required this.category,
    required this.question,
    required this.choice,
    required this.rationale,
    required this.alternatives,
    required this.status,
    this.supersededBy,
    required this.decidedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || ideaId != null) {
      map['idea_id'] = Variable<String>(ideaId);
    }
    if (!nullToAbsent || projectId != null) {
      map['project_id'] = Variable<String>(projectId);
    }
    map['category'] = Variable<String>(category);
    map['question'] = Variable<String>(question);
    map['choice'] = Variable<String>(choice);
    map['rationale'] = Variable<String>(rationale);
    map['alternatives'] = Variable<String>(alternatives);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || supersededBy != null) {
      map['superseded_by'] = Variable<String>(supersededBy);
    }
    {
      map['decided_at'] = Variable<int>(
        Decisions.$converterdecidedAt.toSql(decidedAt),
      );
    }
    return map;
  }

  DecisionsCompanion toCompanion(bool nullToAbsent) {
    return DecisionsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      ideaId: ideaId == null && nullToAbsent
          ? const Value.absent()
          : Value(ideaId),
      projectId: projectId == null && nullToAbsent
          ? const Value.absent()
          : Value(projectId),
      category: Value(category),
      question: Value(question),
      choice: Value(choice),
      rationale: Value(rationale),
      alternatives: Value(alternatives),
      status: Value(status),
      supersededBy: supersededBy == null && nullToAbsent
          ? const Value.absent()
          : Value(supersededBy),
      decidedAt: Value(decidedAt),
    );
  }

  factory DecisionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecisionRow(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      ideaId: serializer.fromJson<String?>(json['idea_id']),
      projectId: serializer.fromJson<String?>(json['project_id']),
      category: serializer.fromJson<String>(json['category']),
      question: serializer.fromJson<String>(json['question']),
      choice: serializer.fromJson<String>(json['choice']),
      rationale: serializer.fromJson<String>(json['rationale']),
      alternatives: serializer.fromJson<String>(json['alternatives']),
      status: serializer.fromJson<String>(json['status']),
      supersededBy: serializer.fromJson<String?>(json['superseded_by']),
      decidedAt: serializer.fromJson<DateTime>(json['decided_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'idea_id': serializer.toJson<String?>(ideaId),
      'project_id': serializer.toJson<String?>(projectId),
      'category': serializer.toJson<String>(category),
      'question': serializer.toJson<String>(question),
      'choice': serializer.toJson<String>(choice),
      'rationale': serializer.toJson<String>(rationale),
      'alternatives': serializer.toJson<String>(alternatives),
      'status': serializer.toJson<String>(status),
      'superseded_by': serializer.toJson<String?>(supersededBy),
      'decided_at': serializer.toJson<DateTime>(decidedAt),
    };
  }

  DecisionRow copyWith({
    String? id,
    String? ownerId,
    Value<String?> ideaId = const Value.absent(),
    Value<String?> projectId = const Value.absent(),
    String? category,
    String? question,
    String? choice,
    String? rationale,
    String? alternatives,
    String? status,
    Value<String?> supersededBy = const Value.absent(),
    DateTime? decidedAt,
  }) => DecisionRow(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    ideaId: ideaId.present ? ideaId.value : this.ideaId,
    projectId: projectId.present ? projectId.value : this.projectId,
    category: category ?? this.category,
    question: question ?? this.question,
    choice: choice ?? this.choice,
    rationale: rationale ?? this.rationale,
    alternatives: alternatives ?? this.alternatives,
    status: status ?? this.status,
    supersededBy: supersededBy.present ? supersededBy.value : this.supersededBy,
    decidedAt: decidedAt ?? this.decidedAt,
  );
  DecisionRow copyWithCompanion(DecisionsCompanion data) {
    return DecisionRow(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      ideaId: data.ideaId.present ? data.ideaId.value : this.ideaId,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      category: data.category.present ? data.category.value : this.category,
      question: data.question.present ? data.question.value : this.question,
      choice: data.choice.present ? data.choice.value : this.choice,
      rationale: data.rationale.present ? data.rationale.value : this.rationale,
      alternatives: data.alternatives.present
          ? data.alternatives.value
          : this.alternatives,
      status: data.status.present ? data.status.value : this.status,
      supersededBy: data.supersededBy.present
          ? data.supersededBy.value
          : this.supersededBy,
      decidedAt: data.decidedAt.present ? data.decidedAt.value : this.decidedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecisionRow(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('ideaId: $ideaId, ')
          ..write('projectId: $projectId, ')
          ..write('category: $category, ')
          ..write('question: $question, ')
          ..write('choice: $choice, ')
          ..write('rationale: $rationale, ')
          ..write('alternatives: $alternatives, ')
          ..write('status: $status, ')
          ..write('supersededBy: $supersededBy, ')
          ..write('decidedAt: $decidedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    ideaId,
    projectId,
    category,
    question,
    choice,
    rationale,
    alternatives,
    status,
    supersededBy,
    decidedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecisionRow &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.ideaId == this.ideaId &&
          other.projectId == this.projectId &&
          other.category == this.category &&
          other.question == this.question &&
          other.choice == this.choice &&
          other.rationale == this.rationale &&
          other.alternatives == this.alternatives &&
          other.status == this.status &&
          other.supersededBy == this.supersededBy &&
          other.decidedAt == this.decidedAt);
}

class DecisionsCompanion extends UpdateCompanion<DecisionRow> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String?> ideaId;
  final Value<String?> projectId;
  final Value<String> category;
  final Value<String> question;
  final Value<String> choice;
  final Value<String> rationale;
  final Value<String> alternatives;
  final Value<String> status;
  final Value<String?> supersededBy;
  final Value<DateTime> decidedAt;
  final Value<int> rowid;
  const DecisionsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.ideaId = const Value.absent(),
    this.projectId = const Value.absent(),
    this.category = const Value.absent(),
    this.question = const Value.absent(),
    this.choice = const Value.absent(),
    this.rationale = const Value.absent(),
    this.alternatives = const Value.absent(),
    this.status = const Value.absent(),
    this.supersededBy = const Value.absent(),
    this.decidedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DecisionsCompanion.insert({
    required String id,
    required String ownerId,
    this.ideaId = const Value.absent(),
    this.projectId = const Value.absent(),
    required String category,
    required String question,
    required String choice,
    required String rationale,
    this.alternatives = const Value.absent(),
    this.status = const Value.absent(),
    this.supersededBy = const Value.absent(),
    required DateTime decidedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       category = Value(category),
       question = Value(question),
       choice = Value(choice),
       rationale = Value(rationale),
       decidedAt = Value(decidedAt);
  static Insertable<DecisionRow> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? ideaId,
    Expression<String>? projectId,
    Expression<String>? category,
    Expression<String>? question,
    Expression<String>? choice,
    Expression<String>? rationale,
    Expression<String>? alternatives,
    Expression<String>? status,
    Expression<String>? supersededBy,
    Expression<int>? decidedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (ideaId != null) 'idea_id': ideaId,
      if (projectId != null) 'project_id': projectId,
      if (category != null) 'category': category,
      if (question != null) 'question': question,
      if (choice != null) 'choice': choice,
      if (rationale != null) 'rationale': rationale,
      if (alternatives != null) 'alternatives': alternatives,
      if (status != null) 'status': status,
      if (supersededBy != null) 'superseded_by': supersededBy,
      if (decidedAt != null) 'decided_at': decidedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DecisionsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String?>? ideaId,
    Value<String?>? projectId,
    Value<String>? category,
    Value<String>? question,
    Value<String>? choice,
    Value<String>? rationale,
    Value<String>? alternatives,
    Value<String>? status,
    Value<String?>? supersededBy,
    Value<DateTime>? decidedAt,
    Value<int>? rowid,
  }) {
    return DecisionsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      ideaId: ideaId ?? this.ideaId,
      projectId: projectId ?? this.projectId,
      category: category ?? this.category,
      question: question ?? this.question,
      choice: choice ?? this.choice,
      rationale: rationale ?? this.rationale,
      alternatives: alternatives ?? this.alternatives,
      status: status ?? this.status,
      supersededBy: supersededBy ?? this.supersededBy,
      decidedAt: decidedAt ?? this.decidedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (ideaId.present) {
      map['idea_id'] = Variable<String>(ideaId.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (choice.present) {
      map['choice'] = Variable<String>(choice.value);
    }
    if (rationale.present) {
      map['rationale'] = Variable<String>(rationale.value);
    }
    if (alternatives.present) {
      map['alternatives'] = Variable<String>(alternatives.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (supersededBy.present) {
      map['superseded_by'] = Variable<String>(supersededBy.value);
    }
    if (decidedAt.present) {
      map['decided_at'] = Variable<int>(
        Decisions.$converterdecidedAt.toSql(decidedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecisionsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('ideaId: $ideaId, ')
          ..write('projectId: $projectId, ')
          ..write('category: $category, ')
          ..write('question: $question, ')
          ..write('choice: $choice, ')
          ..write('rationale: $rationale, ')
          ..write('alternatives: $alternatives, ')
          ..write('status: $status, ')
          ..write('supersededBy: $supersededBy, ')
          ..write('decidedAt: $decidedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Events extends Table with TableInfo<Events, EventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Events(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ideaIdMeta = const VerificationMeta('ideaId');
  late final GeneratedColumn<String> ideaId = GeneratedColumn<String>(
    'idea_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _actorMeta = const VerificationMeta('actor');
  late final GeneratedColumn<String> actor = GeneratedColumn<String>(
    'actor',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'{}\'',
    defaultValue: const CustomExpression('\'{}\''),
  );
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(Events.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    ideaId,
    projectId,
    actor,
    type,
    payload,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'events';
  @override
  VerificationContext validateIntegrity(
    Insertable<EventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('idea_id')) {
      context.handle(
        _ideaIdMeta,
        ideaId.isAcceptableOrUnknown(data['idea_id']!, _ideaIdMeta),
      );
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    }
    if (data.containsKey('actor')) {
      context.handle(
        _actorMeta,
        actor.isAcceptableOrUnknown(data['actor']!, _actorMeta),
      );
    } else if (isInserting) {
      context.missing(_actorMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      ideaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idea_id'],
      ),
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      ),
      actor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actor'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: Events.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  Events createAlias(String alias) {
    return Events(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMillisConverter();
  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(owner_id)REFERENCES users(id)',
    'CONSTRAINT events_actor CHECK(actor IN (\'user\', \'system\', \'agent\'))',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class EventRow extends DataClass implements Insertable<EventRow> {
  final int id;
  final String ownerId;
  final String? ideaId;
  final String? projectId;
  final String actor;
  final String type;
  final String payload;
  final DateTime createdAt;
  const EventRow({
    required this.id,
    required this.ownerId,
    this.ideaId,
    this.projectId,
    required this.actor,
    required this.type,
    required this.payload,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || ideaId != null) {
      map['idea_id'] = Variable<String>(ideaId);
    }
    if (!nullToAbsent || projectId != null) {
      map['project_id'] = Variable<String>(projectId);
    }
    map['actor'] = Variable<String>(actor);
    map['type'] = Variable<String>(type);
    map['payload'] = Variable<String>(payload);
    {
      map['created_at'] = Variable<int>(
        Events.$convertercreatedAt.toSql(createdAt),
      );
    }
    return map;
  }

  EventsCompanion toCompanion(bool nullToAbsent) {
    return EventsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      ideaId: ideaId == null && nullToAbsent
          ? const Value.absent()
          : Value(ideaId),
      projectId: projectId == null && nullToAbsent
          ? const Value.absent()
          : Value(projectId),
      actor: Value(actor),
      type: Value(type),
      payload: Value(payload),
      createdAt: Value(createdAt),
    );
  }

  factory EventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EventRow(
      id: serializer.fromJson<int>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      ideaId: serializer.fromJson<String?>(json['idea_id']),
      projectId: serializer.fromJson<String?>(json['project_id']),
      actor: serializer.fromJson<String>(json['actor']),
      type: serializer.fromJson<String>(json['type']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'idea_id': serializer.toJson<String?>(ideaId),
      'project_id': serializer.toJson<String?>(projectId),
      'actor': serializer.toJson<String>(actor),
      'type': serializer.toJson<String>(type),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<DateTime>(createdAt),
    };
  }

  EventRow copyWith({
    int? id,
    String? ownerId,
    Value<String?> ideaId = const Value.absent(),
    Value<String?> projectId = const Value.absent(),
    String? actor,
    String? type,
    String? payload,
    DateTime? createdAt,
  }) => EventRow(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    ideaId: ideaId.present ? ideaId.value : this.ideaId,
    projectId: projectId.present ? projectId.value : this.projectId,
    actor: actor ?? this.actor,
    type: type ?? this.type,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
  );
  EventRow copyWithCompanion(EventsCompanion data) {
    return EventRow(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      ideaId: data.ideaId.present ? data.ideaId.value : this.ideaId,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      actor: data.actor.present ? data.actor.value : this.actor,
      type: data.type.present ? data.type.value : this.type,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EventRow(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('ideaId: $ideaId, ')
          ..write('projectId: $projectId, ')
          ..write('actor: $actor, ')
          ..write('type: $type, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    ideaId,
    projectId,
    actor,
    type,
    payload,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EventRow &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.ideaId == this.ideaId &&
          other.projectId == this.projectId &&
          other.actor == this.actor &&
          other.type == this.type &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt);
}

class EventsCompanion extends UpdateCompanion<EventRow> {
  final Value<int> id;
  final Value<String> ownerId;
  final Value<String?> ideaId;
  final Value<String?> projectId;
  final Value<String> actor;
  final Value<String> type;
  final Value<String> payload;
  final Value<DateTime> createdAt;
  const EventsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.ideaId = const Value.absent(),
    this.projectId = const Value.absent(),
    this.actor = const Value.absent(),
    this.type = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  EventsCompanion.insert({
    this.id = const Value.absent(),
    required String ownerId,
    this.ideaId = const Value.absent(),
    this.projectId = const Value.absent(),
    required String actor,
    required String type,
    this.payload = const Value.absent(),
    required DateTime createdAt,
  }) : ownerId = Value(ownerId),
       actor = Value(actor),
       type = Value(type),
       createdAt = Value(createdAt);
  static Insertable<EventRow> custom({
    Expression<int>? id,
    Expression<String>? ownerId,
    Expression<String>? ideaId,
    Expression<String>? projectId,
    Expression<String>? actor,
    Expression<String>? type,
    Expression<String>? payload,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (ideaId != null) 'idea_id': ideaId,
      if (projectId != null) 'project_id': projectId,
      if (actor != null) 'actor': actor,
      if (type != null) 'type': type,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  EventsCompanion copyWith({
    Value<int>? id,
    Value<String>? ownerId,
    Value<String?>? ideaId,
    Value<String?>? projectId,
    Value<String>? actor,
    Value<String>? type,
    Value<String>? payload,
    Value<DateTime>? createdAt,
  }) {
    return EventsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      ideaId: ideaId ?? this.ideaId,
      projectId: projectId ?? this.projectId,
      actor: actor ?? this.actor,
      type: type ?? this.type,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (ideaId.present) {
      map['idea_id'] = Variable<String>(ideaId.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (actor.present) {
      map['actor'] = Variable<String>(actor.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        Events.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('ideaId: $ideaId, ')
          ..write('projectId: $projectId, ')
          ..write('actor: $actor, ')
          ..write('type: $type, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class Suggestions extends Table with TableInfo<Suggestions, SuggestionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Suggestions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ideaIdMeta = const VerificationMeta('ideaId');
  late final GeneratedColumn<String> ideaId = GeneratedColumn<String>(
    'idea_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'pending\'',
    defaultValue: const CustomExpression('\'pending\''),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(Suggestions.$convertercreatedAt);
  late final GeneratedColumnWithTypeConverter<DateTime?, int> resolvedAt =
      GeneratedColumn<int>(
        'resolved_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        $customConstraints: '',
      ).withConverter<DateTime?>(Suggestions.$converterresolvedAtn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    ideaId,
    projectId,
    kind,
    payload,
    status,
    source,
    createdAt,
    resolvedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'suggestions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SuggestionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('idea_id')) {
      context.handle(
        _ideaIdMeta,
        ideaId.isAcceptableOrUnknown(data['idea_id']!, _ideaIdMeta),
      );
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SuggestionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SuggestionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      ideaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idea_id'],
      ),
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      createdAt: Suggestions.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      resolvedAt: Suggestions.$converterresolvedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}resolved_at'],
        ),
      ),
    );
  }

  @override
  Suggestions createAlias(String alias) {
    return Suggestions(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterresolvedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime?, int?> $converterresolvedAtn =
      NullAwareTypeConverter.wrap($converterresolvedAt);
  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(owner_id)REFERENCES users(id)',
    'FOREIGN KEY(idea_id)REFERENCES ideas(id)',
    'CONSTRAINT suggestions_kind CHECK(kind IN (\'research_brief\', \'decision_draft\', \'plan_patch\'))',
    'CONSTRAINT suggestions_status CHECK(status IN (\'pending\', \'accepted\', \'rejected\', \'expired\'))',
    'CONSTRAINT suggestions_source CHECK(length(trim(source)) > 0)',
    'CONSTRAINT suggestions_resolved CHECK((status = \'pending\')=(resolved_at IS NULL))',
    'CONSTRAINT suggestions_target CHECK((idea_id IS NOT NULL)+(project_id IS NOT NULL)= 1)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class SuggestionRow extends DataClass implements Insertable<SuggestionRow> {
  final String id;
  final String ownerId;
  final String? ideaId;
  final String? projectId;
  final String kind;
  final String payload;
  final String status;
  final String source;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  const SuggestionRow({
    required this.id,
    required this.ownerId,
    this.ideaId,
    this.projectId,
    required this.kind,
    required this.payload,
    required this.status,
    required this.source,
    required this.createdAt,
    this.resolvedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || ideaId != null) {
      map['idea_id'] = Variable<String>(ideaId);
    }
    if (!nullToAbsent || projectId != null) {
      map['project_id'] = Variable<String>(projectId);
    }
    map['kind'] = Variable<String>(kind);
    map['payload'] = Variable<String>(payload);
    map['status'] = Variable<String>(status);
    map['source'] = Variable<String>(source);
    {
      map['created_at'] = Variable<int>(
        Suggestions.$convertercreatedAt.toSql(createdAt),
      );
    }
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<int>(
        Suggestions.$converterresolvedAtn.toSql(resolvedAt),
      );
    }
    return map;
  }

  SuggestionsCompanion toCompanion(bool nullToAbsent) {
    return SuggestionsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      ideaId: ideaId == null && nullToAbsent
          ? const Value.absent()
          : Value(ideaId),
      projectId: projectId == null && nullToAbsent
          ? const Value.absent()
          : Value(projectId),
      kind: Value(kind),
      payload: Value(payload),
      status: Value(status),
      source: Value(source),
      createdAt: Value(createdAt),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
    );
  }

  factory SuggestionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SuggestionRow(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      ideaId: serializer.fromJson<String?>(json['idea_id']),
      projectId: serializer.fromJson<String?>(json['project_id']),
      kind: serializer.fromJson<String>(json['kind']),
      payload: serializer.fromJson<String>(json['payload']),
      status: serializer.fromJson<String>(json['status']),
      source: serializer.fromJson<String>(json['source']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
      resolvedAt: serializer.fromJson<DateTime?>(json['resolved_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'idea_id': serializer.toJson<String?>(ideaId),
      'project_id': serializer.toJson<String?>(projectId),
      'kind': serializer.toJson<String>(kind),
      'payload': serializer.toJson<String>(payload),
      'status': serializer.toJson<String>(status),
      'source': serializer.toJson<String>(source),
      'created_at': serializer.toJson<DateTime>(createdAt),
      'resolved_at': serializer.toJson<DateTime?>(resolvedAt),
    };
  }

  SuggestionRow copyWith({
    String? id,
    String? ownerId,
    Value<String?> ideaId = const Value.absent(),
    Value<String?> projectId = const Value.absent(),
    String? kind,
    String? payload,
    String? status,
    String? source,
    DateTime? createdAt,
    Value<DateTime?> resolvedAt = const Value.absent(),
  }) => SuggestionRow(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    ideaId: ideaId.present ? ideaId.value : this.ideaId,
    projectId: projectId.present ? projectId.value : this.projectId,
    kind: kind ?? this.kind,
    payload: payload ?? this.payload,
    status: status ?? this.status,
    source: source ?? this.source,
    createdAt: createdAt ?? this.createdAt,
    resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
  );
  SuggestionRow copyWithCompanion(SuggestionsCompanion data) {
    return SuggestionRow(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      ideaId: data.ideaId.present ? data.ideaId.value : this.ideaId,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      kind: data.kind.present ? data.kind.value : this.kind,
      payload: data.payload.present ? data.payload.value : this.payload,
      status: data.status.present ? data.status.value : this.status,
      source: data.source.present ? data.source.value : this.source,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      resolvedAt: data.resolvedAt.present
          ? data.resolvedAt.value
          : this.resolvedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SuggestionRow(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('ideaId: $ideaId, ')
          ..write('projectId: $projectId, ')
          ..write('kind: $kind, ')
          ..write('payload: $payload, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt, ')
          ..write('resolvedAt: $resolvedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    ideaId,
    projectId,
    kind,
    payload,
    status,
    source,
    createdAt,
    resolvedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SuggestionRow &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.ideaId == this.ideaId &&
          other.projectId == this.projectId &&
          other.kind == this.kind &&
          other.payload == this.payload &&
          other.status == this.status &&
          other.source == this.source &&
          other.createdAt == this.createdAt &&
          other.resolvedAt == this.resolvedAt);
}

class SuggestionsCompanion extends UpdateCompanion<SuggestionRow> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String?> ideaId;
  final Value<String?> projectId;
  final Value<String> kind;
  final Value<String> payload;
  final Value<String> status;
  final Value<String> source;
  final Value<DateTime> createdAt;
  final Value<DateTime?> resolvedAt;
  final Value<int> rowid;
  const SuggestionsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.ideaId = const Value.absent(),
    this.projectId = const Value.absent(),
    this.kind = const Value.absent(),
    this.payload = const Value.absent(),
    this.status = const Value.absent(),
    this.source = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SuggestionsCompanion.insert({
    required String id,
    required String ownerId,
    this.ideaId = const Value.absent(),
    this.projectId = const Value.absent(),
    required String kind,
    required String payload,
    this.status = const Value.absent(),
    required String source,
    required DateTime createdAt,
    this.resolvedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       kind = Value(kind),
       payload = Value(payload),
       source = Value(source),
       createdAt = Value(createdAt);
  static Insertable<SuggestionRow> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? ideaId,
    Expression<String>? projectId,
    Expression<String>? kind,
    Expression<String>? payload,
    Expression<String>? status,
    Expression<String>? source,
    Expression<int>? createdAt,
    Expression<int>? resolvedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (ideaId != null) 'idea_id': ideaId,
      if (projectId != null) 'project_id': projectId,
      if (kind != null) 'kind': kind,
      if (payload != null) 'payload': payload,
      if (status != null) 'status': status,
      if (source != null) 'source': source,
      if (createdAt != null) 'created_at': createdAt,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SuggestionsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String?>? ideaId,
    Value<String?>? projectId,
    Value<String>? kind,
    Value<String>? payload,
    Value<String>? status,
    Value<String>? source,
    Value<DateTime>? createdAt,
    Value<DateTime?>? resolvedAt,
    Value<int>? rowid,
  }) {
    return SuggestionsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      ideaId: ideaId ?? this.ideaId,
      projectId: projectId ?? this.projectId,
      kind: kind ?? this.kind,
      payload: payload ?? this.payload,
      status: status ?? this.status,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (ideaId.present) {
      map['idea_id'] = Variable<String>(ideaId.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        Suggestions.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<int>(
        Suggestions.$converterresolvedAtn.toSql(resolvedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SuggestionsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('ideaId: $ideaId, ')
          ..write('projectId: $projectId, ')
          ..write('kind: $kind, ')
          ..write('payload: $payload, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class IdeaEvidence extends Table with TableInfo<IdeaEvidence, IdeaEvidenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  IdeaEvidence(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ideaIdMeta = const VerificationMeta('ideaId');
  late final GeneratedColumn<String> ideaId = GeneratedColumn<String>(
    'idea_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _polarityMeta = const VerificationMeta(
    'polarity',
  );
  late final GeneratedColumn<String> polarity = GeneratedColumn<String>(
    'polarity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _strengthMeta = const VerificationMeta(
    'strength',
  );
  late final GeneratedColumn<String> strength = GeneratedColumn<String>(
    'strength',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _claimMeta = const VerificationMeta('claim');
  late final GeneratedColumn<String> claim = GeneratedColumn<String>(
    'claim',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sourceRefMeta = const VerificationMeta(
    'sourceRef',
  );
  late final GeneratedColumn<String> sourceRef = GeneratedColumn<String>(
    'source_ref',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  late final GeneratedColumnWithTypeConverter<DateTime, int> observedAt =
      GeneratedColumn<int>(
        'observed_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(IdeaEvidence.$converterobservedAt);
  static const VerificationMeta _briefSuggestionIdMeta = const VerificationMeta(
    'briefSuggestionId',
  );
  late final GeneratedColumn<String> briefSuggestionId =
      GeneratedColumn<String>(
        'brief_suggestion_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _dedupeKeyMeta = const VerificationMeta(
    'dedupeKey',
  );
  late final GeneratedColumn<String> dedupeKey = GeneratedColumn<String>(
    'dedupe_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(IdeaEvidence.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    ideaId,
    kind,
    polarity,
    strength,
    claim,
    sourceRef,
    observedAt,
    briefSuggestionId,
    dedupeKey,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'idea_evidence';
  @override
  VerificationContext validateIntegrity(
    Insertable<IdeaEvidenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('idea_id')) {
      context.handle(
        _ideaIdMeta,
        ideaId.isAcceptableOrUnknown(data['idea_id']!, _ideaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ideaIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('polarity')) {
      context.handle(
        _polarityMeta,
        polarity.isAcceptableOrUnknown(data['polarity']!, _polarityMeta),
      );
    } else if (isInserting) {
      context.missing(_polarityMeta);
    }
    if (data.containsKey('strength')) {
      context.handle(
        _strengthMeta,
        strength.isAcceptableOrUnknown(data['strength']!, _strengthMeta),
      );
    } else if (isInserting) {
      context.missing(_strengthMeta);
    }
    if (data.containsKey('claim')) {
      context.handle(
        _claimMeta,
        claim.isAcceptableOrUnknown(data['claim']!, _claimMeta),
      );
    } else if (isInserting) {
      context.missing(_claimMeta);
    }
    if (data.containsKey('source_ref')) {
      context.handle(
        _sourceRefMeta,
        sourceRef.isAcceptableOrUnknown(data['source_ref']!, _sourceRefMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceRefMeta);
    }
    if (data.containsKey('brief_suggestion_id')) {
      context.handle(
        _briefSuggestionIdMeta,
        briefSuggestionId.isAcceptableOrUnknown(
          data['brief_suggestion_id']!,
          _briefSuggestionIdMeta,
        ),
      );
    }
    if (data.containsKey('dedupe_key')) {
      context.handle(
        _dedupeKeyMeta,
        dedupeKey.isAcceptableOrUnknown(data['dedupe_key']!, _dedupeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dedupeKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {ownerId, ideaId, dedupeKey},
  ];
  @override
  IdeaEvidenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IdeaEvidenceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      ideaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idea_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      polarity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}polarity'],
      )!,
      strength: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}strength'],
      )!,
      claim: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}claim'],
      )!,
      sourceRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_ref'],
      )!,
      observedAt: IdeaEvidence.$converterobservedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}observed_at'],
        )!,
      ),
      briefSuggestionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brief_suggestion_id'],
      ),
      dedupeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedupe_key'],
      )!,
      createdAt: IdeaEvidence.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  IdeaEvidence createAlias(String alias) {
    return IdeaEvidence(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterobservedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMillisConverter();
  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(owner_id)REFERENCES users(id)',
    'FOREIGN KEY(idea_id)REFERENCES ideas(id)',
    'FOREIGN KEY(brief_suggestion_id)REFERENCES suggestions(id)',
    'CONSTRAINT idea_evidence_kind CHECK(kind IN (\'manual\', \'brief\'))',
    'CONSTRAINT idea_evidence_polarity CHECK(polarity IN (\'supports\', \'contradicts\'))',
    'CONSTRAINT idea_evidence_strength CHECK(strength IN (\'weak\', \'medium\', \'strong\'))',
    'CONSTRAINT idea_evidence_claim_len CHECK(length(trim(claim)) BETWEEN 1 AND 280 AND claim = trim(claim))',
    'CONSTRAINT idea_evidence_source_ref_len CHECK(length(trim(source_ref)) BETWEEN 1 AND 500 AND source_ref = trim(source_ref))',
    'CONSTRAINT idea_evidence_brief CHECK((kind = \'brief\')=(brief_suggestion_id IS NOT NULL))',
    'CONSTRAINT idea_evidence_dedupe UNIQUE(owner_id, idea_id, dedupe_key)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class IdeaEvidenceRow extends DataClass implements Insertable<IdeaEvidenceRow> {
  final String id;
  final String ownerId;
  final String ideaId;
  final String kind;
  final String polarity;
  final String strength;
  final String claim;
  final String sourceRef;
  final DateTime observedAt;
  final String? briefSuggestionId;
  final String dedupeKey;
  final DateTime createdAt;
  const IdeaEvidenceRow({
    required this.id,
    required this.ownerId,
    required this.ideaId,
    required this.kind,
    required this.polarity,
    required this.strength,
    required this.claim,
    required this.sourceRef,
    required this.observedAt,
    this.briefSuggestionId,
    required this.dedupeKey,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['idea_id'] = Variable<String>(ideaId);
    map['kind'] = Variable<String>(kind);
    map['polarity'] = Variable<String>(polarity);
    map['strength'] = Variable<String>(strength);
    map['claim'] = Variable<String>(claim);
    map['source_ref'] = Variable<String>(sourceRef);
    {
      map['observed_at'] = Variable<int>(
        IdeaEvidence.$converterobservedAt.toSql(observedAt),
      );
    }
    if (!nullToAbsent || briefSuggestionId != null) {
      map['brief_suggestion_id'] = Variable<String>(briefSuggestionId);
    }
    map['dedupe_key'] = Variable<String>(dedupeKey);
    {
      map['created_at'] = Variable<int>(
        IdeaEvidence.$convertercreatedAt.toSql(createdAt),
      );
    }
    return map;
  }

  IdeaEvidenceCompanion toCompanion(bool nullToAbsent) {
    return IdeaEvidenceCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      ideaId: Value(ideaId),
      kind: Value(kind),
      polarity: Value(polarity),
      strength: Value(strength),
      claim: Value(claim),
      sourceRef: Value(sourceRef),
      observedAt: Value(observedAt),
      briefSuggestionId: briefSuggestionId == null && nullToAbsent
          ? const Value.absent()
          : Value(briefSuggestionId),
      dedupeKey: Value(dedupeKey),
      createdAt: Value(createdAt),
    );
  }

  factory IdeaEvidenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IdeaEvidenceRow(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      ideaId: serializer.fromJson<String>(json['idea_id']),
      kind: serializer.fromJson<String>(json['kind']),
      polarity: serializer.fromJson<String>(json['polarity']),
      strength: serializer.fromJson<String>(json['strength']),
      claim: serializer.fromJson<String>(json['claim']),
      sourceRef: serializer.fromJson<String>(json['source_ref']),
      observedAt: serializer.fromJson<DateTime>(json['observed_at']),
      briefSuggestionId: serializer.fromJson<String?>(
        json['brief_suggestion_id'],
      ),
      dedupeKey: serializer.fromJson<String>(json['dedupe_key']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'idea_id': serializer.toJson<String>(ideaId),
      'kind': serializer.toJson<String>(kind),
      'polarity': serializer.toJson<String>(polarity),
      'strength': serializer.toJson<String>(strength),
      'claim': serializer.toJson<String>(claim),
      'source_ref': serializer.toJson<String>(sourceRef),
      'observed_at': serializer.toJson<DateTime>(observedAt),
      'brief_suggestion_id': serializer.toJson<String?>(briefSuggestionId),
      'dedupe_key': serializer.toJson<String>(dedupeKey),
      'created_at': serializer.toJson<DateTime>(createdAt),
    };
  }

  IdeaEvidenceRow copyWith({
    String? id,
    String? ownerId,
    String? ideaId,
    String? kind,
    String? polarity,
    String? strength,
    String? claim,
    String? sourceRef,
    DateTime? observedAt,
    Value<String?> briefSuggestionId = const Value.absent(),
    String? dedupeKey,
    DateTime? createdAt,
  }) => IdeaEvidenceRow(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    ideaId: ideaId ?? this.ideaId,
    kind: kind ?? this.kind,
    polarity: polarity ?? this.polarity,
    strength: strength ?? this.strength,
    claim: claim ?? this.claim,
    sourceRef: sourceRef ?? this.sourceRef,
    observedAt: observedAt ?? this.observedAt,
    briefSuggestionId: briefSuggestionId.present
        ? briefSuggestionId.value
        : this.briefSuggestionId,
    dedupeKey: dedupeKey ?? this.dedupeKey,
    createdAt: createdAt ?? this.createdAt,
  );
  IdeaEvidenceRow copyWithCompanion(IdeaEvidenceCompanion data) {
    return IdeaEvidenceRow(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      ideaId: data.ideaId.present ? data.ideaId.value : this.ideaId,
      kind: data.kind.present ? data.kind.value : this.kind,
      polarity: data.polarity.present ? data.polarity.value : this.polarity,
      strength: data.strength.present ? data.strength.value : this.strength,
      claim: data.claim.present ? data.claim.value : this.claim,
      sourceRef: data.sourceRef.present ? data.sourceRef.value : this.sourceRef,
      observedAt: data.observedAt.present
          ? data.observedAt.value
          : this.observedAt,
      briefSuggestionId: data.briefSuggestionId.present
          ? data.briefSuggestionId.value
          : this.briefSuggestionId,
      dedupeKey: data.dedupeKey.present ? data.dedupeKey.value : this.dedupeKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IdeaEvidenceRow(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('ideaId: $ideaId, ')
          ..write('kind: $kind, ')
          ..write('polarity: $polarity, ')
          ..write('strength: $strength, ')
          ..write('claim: $claim, ')
          ..write('sourceRef: $sourceRef, ')
          ..write('observedAt: $observedAt, ')
          ..write('briefSuggestionId: $briefSuggestionId, ')
          ..write('dedupeKey: $dedupeKey, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    ideaId,
    kind,
    polarity,
    strength,
    claim,
    sourceRef,
    observedAt,
    briefSuggestionId,
    dedupeKey,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IdeaEvidenceRow &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.ideaId == this.ideaId &&
          other.kind == this.kind &&
          other.polarity == this.polarity &&
          other.strength == this.strength &&
          other.claim == this.claim &&
          other.sourceRef == this.sourceRef &&
          other.observedAt == this.observedAt &&
          other.briefSuggestionId == this.briefSuggestionId &&
          other.dedupeKey == this.dedupeKey &&
          other.createdAt == this.createdAt);
}

class IdeaEvidenceCompanion extends UpdateCompanion<IdeaEvidenceRow> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> ideaId;
  final Value<String> kind;
  final Value<String> polarity;
  final Value<String> strength;
  final Value<String> claim;
  final Value<String> sourceRef;
  final Value<DateTime> observedAt;
  final Value<String?> briefSuggestionId;
  final Value<String> dedupeKey;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const IdeaEvidenceCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.ideaId = const Value.absent(),
    this.kind = const Value.absent(),
    this.polarity = const Value.absent(),
    this.strength = const Value.absent(),
    this.claim = const Value.absent(),
    this.sourceRef = const Value.absent(),
    this.observedAt = const Value.absent(),
    this.briefSuggestionId = const Value.absent(),
    this.dedupeKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IdeaEvidenceCompanion.insert({
    required String id,
    required String ownerId,
    required String ideaId,
    required String kind,
    required String polarity,
    required String strength,
    required String claim,
    required String sourceRef,
    required DateTime observedAt,
    this.briefSuggestionId = const Value.absent(),
    required String dedupeKey,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ownerId = Value(ownerId),
       ideaId = Value(ideaId),
       kind = Value(kind),
       polarity = Value(polarity),
       strength = Value(strength),
       claim = Value(claim),
       sourceRef = Value(sourceRef),
       observedAt = Value(observedAt),
       dedupeKey = Value(dedupeKey),
       createdAt = Value(createdAt);
  static Insertable<IdeaEvidenceRow> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? ideaId,
    Expression<String>? kind,
    Expression<String>? polarity,
    Expression<String>? strength,
    Expression<String>? claim,
    Expression<String>? sourceRef,
    Expression<int>? observedAt,
    Expression<String>? briefSuggestionId,
    Expression<String>? dedupeKey,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (ideaId != null) 'idea_id': ideaId,
      if (kind != null) 'kind': kind,
      if (polarity != null) 'polarity': polarity,
      if (strength != null) 'strength': strength,
      if (claim != null) 'claim': claim,
      if (sourceRef != null) 'source_ref': sourceRef,
      if (observedAt != null) 'observed_at': observedAt,
      if (briefSuggestionId != null) 'brief_suggestion_id': briefSuggestionId,
      if (dedupeKey != null) 'dedupe_key': dedupeKey,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IdeaEvidenceCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? ideaId,
    Value<String>? kind,
    Value<String>? polarity,
    Value<String>? strength,
    Value<String>? claim,
    Value<String>? sourceRef,
    Value<DateTime>? observedAt,
    Value<String?>? briefSuggestionId,
    Value<String>? dedupeKey,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return IdeaEvidenceCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      ideaId: ideaId ?? this.ideaId,
      kind: kind ?? this.kind,
      polarity: polarity ?? this.polarity,
      strength: strength ?? this.strength,
      claim: claim ?? this.claim,
      sourceRef: sourceRef ?? this.sourceRef,
      observedAt: observedAt ?? this.observedAt,
      briefSuggestionId: briefSuggestionId ?? this.briefSuggestionId,
      dedupeKey: dedupeKey ?? this.dedupeKey,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (ideaId.present) {
      map['idea_id'] = Variable<String>(ideaId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (polarity.present) {
      map['polarity'] = Variable<String>(polarity.value);
    }
    if (strength.present) {
      map['strength'] = Variable<String>(strength.value);
    }
    if (claim.present) {
      map['claim'] = Variable<String>(claim.value);
    }
    if (sourceRef.present) {
      map['source_ref'] = Variable<String>(sourceRef.value);
    }
    if (observedAt.present) {
      map['observed_at'] = Variable<int>(
        IdeaEvidence.$converterobservedAt.toSql(observedAt.value),
      );
    }
    if (briefSuggestionId.present) {
      map['brief_suggestion_id'] = Variable<String>(briefSuggestionId.value);
    }
    if (dedupeKey.present) {
      map['dedupe_key'] = Variable<String>(dedupeKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        IdeaEvidence.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IdeaEvidenceCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('ideaId: $ideaId, ')
          ..write('kind: $kind, ')
          ..write('polarity: $polarity, ')
          ..write('strength: $strength, ')
          ..write('claim: $claim, ')
          ..write('sourceRef: $sourceRef, ')
          ..write('observedAt: $observedAt, ')
          ..write('briefSuggestionId: $briefSuggestionId, ')
          ..write('dedupeKey: $dedupeKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Hypotheses extends Table with TableInfo<Hypotheses, HypothesisRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Hypotheses(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ideaIdMeta = const VerificationMeta('ideaId');
  late final GeneratedColumn<String> ideaId = GeneratedColumn<String>(
    'idea_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _statementMeta = const VerificationMeta(
    'statement',
  );
  late final GeneratedColumn<String> statement = GeneratedColumn<String>(
    'statement',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(Hypotheses.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    ideaId,
    kind,
    statement,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hypotheses';
  @override
  VerificationContext validateIntegrity(
    Insertable<HypothesisRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('idea_id')) {
      context.handle(
        _ideaIdMeta,
        ideaId.isAcceptableOrUnknown(data['idea_id']!, _ideaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ideaIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('statement')) {
      context.handle(
        _statementMeta,
        statement.isAcceptableOrUnknown(data['statement']!, _statementMeta),
      );
    } else if (isInserting) {
      context.missing(_statementMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HypothesisRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HypothesisRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      ideaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idea_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      statement: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}statement'],
      )!,
      createdAt: Hypotheses.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  Hypotheses createAlias(String alias) {
    return Hypotheses(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMillisConverter();
  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(owner_id)REFERENCES users(id)',
    'FOREIGN KEY(idea_id)REFERENCES ideas(id)',
    'CONSTRAINT hypotheses_kind CHECK(kind IN (\'icp\', \'problem\', \'channel\', \'price\', \'willingness_to_pay\'))',
    'CONSTRAINT hypotheses_statement_len CHECK(length(trim(statement)) BETWEEN 1 AND 280 AND statement = trim(statement))',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class HypothesisRow extends DataClass implements Insertable<HypothesisRow> {
  final String id;
  final String ownerId;
  final String ideaId;
  final String kind;
  final String statement;
  final DateTime createdAt;
  const HypothesisRow({
    required this.id,
    required this.ownerId,
    required this.ideaId,
    required this.kind,
    required this.statement,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['idea_id'] = Variable<String>(ideaId);
    map['kind'] = Variable<String>(kind);
    map['statement'] = Variable<String>(statement);
    {
      map['created_at'] = Variable<int>(
        Hypotheses.$convertercreatedAt.toSql(createdAt),
      );
    }
    return map;
  }

  HypothesesCompanion toCompanion(bool nullToAbsent) {
    return HypothesesCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      ideaId: Value(ideaId),
      kind: Value(kind),
      statement: Value(statement),
      createdAt: Value(createdAt),
    );
  }

  factory HypothesisRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HypothesisRow(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      ideaId: serializer.fromJson<String>(json['idea_id']),
      kind: serializer.fromJson<String>(json['kind']),
      statement: serializer.fromJson<String>(json['statement']),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'idea_id': serializer.toJson<String>(ideaId),
      'kind': serializer.toJson<String>(kind),
      'statement': serializer.toJson<String>(statement),
      'created_at': serializer.toJson<DateTime>(createdAt),
    };
  }

  HypothesisRow copyWith({
    String? id,
    String? ownerId,
    String? ideaId,
    String? kind,
    String? statement,
    DateTime? createdAt,
  }) => HypothesisRow(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    ideaId: ideaId ?? this.ideaId,
    kind: kind ?? this.kind,
    statement: statement ?? this.statement,
    createdAt: createdAt ?? this.createdAt,
  );
  HypothesisRow copyWithCompanion(HypothesesCompanion data) {
    return HypothesisRow(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      ideaId: data.ideaId.present ? data.ideaId.value : this.ideaId,
      kind: data.kind.present ? data.kind.value : this.kind,
      statement: data.statement.present ? data.statement.value : this.statement,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HypothesisRow(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('ideaId: $ideaId, ')
          ..write('kind: $kind, ')
          ..write('statement: $statement, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, ownerId, ideaId, kind, statement, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HypothesisRow &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.ideaId == this.ideaId &&
          other.kind == this.kind &&
          other.statement == this.statement &&
          other.createdAt == this.createdAt);
}

class HypothesesCompanion extends UpdateCompanion<HypothesisRow> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> ideaId;
  final Value<String> kind;
  final Value<String> statement;
  final Value<DateTime> createdAt;
  const HypothesesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.ideaId = const Value.absent(),
    this.kind = const Value.absent(),
    this.statement = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  HypothesesCompanion.insert({
    required String id,
    required String ownerId,
    required String ideaId,
    required String kind,
    required String statement,
    required DateTime createdAt,
  }) : id = Value(id),
       ownerId = Value(ownerId),
       ideaId = Value(ideaId),
       kind = Value(kind),
       statement = Value(statement),
       createdAt = Value(createdAt);
  static Insertable<HypothesisRow> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? ideaId,
    Expression<String>? kind,
    Expression<String>? statement,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (ideaId != null) 'idea_id': ideaId,
      if (kind != null) 'kind': kind,
      if (statement != null) 'statement': statement,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  HypothesesCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? ideaId,
    Value<String>? kind,
    Value<String>? statement,
    Value<DateTime>? createdAt,
  }) {
    return HypothesesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      ideaId: ideaId ?? this.ideaId,
      kind: kind ?? this.kind,
      statement: statement ?? this.statement,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (ideaId.present) {
      map['idea_id'] = Variable<String>(ideaId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (statement.present) {
      map['statement'] = Variable<String>(statement.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        Hypotheses.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HypothesesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('ideaId: $ideaId, ')
          ..write('kind: $kind, ')
          ..write('statement: $statement, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class Experiments extends Table with TableInfo<Experiments, ExperimentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Experiments(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _hypothesisIdMeta = const VerificationMeta(
    'hypothesisId',
  );
  late final GeneratedColumn<String> hypothesisId = GeneratedColumn<String>(
    'hypothesis_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _metricMeta = const VerificationMeta('metric');
  late final GeneratedColumn<String> metric = GeneratedColumn<String>(
    'metric',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _successValueMeta = const VerificationMeta(
    'successValue',
  );
  late final GeneratedColumn<double> successValue = GeneratedColumn<double>(
    'success_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _stopValueMeta = const VerificationMeta(
    'stopValue',
  );
  late final GeneratedColumn<double> stopValue = GeneratedColumn<double>(
    'stop_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  late final GeneratedColumnWithTypeConverter<DateTime, int> deadline =
      GeneratedColumn<int>(
        'deadline',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(Experiments.$converterdeadline);
  static const VerificationMeta _resultValueMeta = const VerificationMeta(
    'resultValue',
  );
  late final GeneratedColumn<double> resultValue = GeneratedColumn<double>(
    'result_value',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _resultSourceMeta = const VerificationMeta(
    'resultSource',
  );
  late final GeneratedColumn<String> resultSource = GeneratedColumn<String>(
    'result_source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _resultRefMeta = const VerificationMeta(
    'resultRef',
  );
  late final GeneratedColumn<String> resultRef = GeneratedColumn<String>(
    'result_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  late final GeneratedColumnWithTypeConverter<DateTime?, int> resultRecordedAt =
      GeneratedColumn<int>(
        'result_recorded_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        $customConstraints: '',
      ).withConverter<DateTime?>(Experiments.$converterresultRecordedAtn);
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(Experiments.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    hypothesisId,
    method,
    metric,
    unit,
    direction,
    successValue,
    stopValue,
    deadline,
    resultValue,
    resultSource,
    resultRef,
    resultRecordedAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'experiments';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExperimentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('hypothesis_id')) {
      context.handle(
        _hypothesisIdMeta,
        hypothesisId.isAcceptableOrUnknown(
          data['hypothesis_id']!,
          _hypothesisIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_hypothesisIdMeta);
    }
    if (data.containsKey('method')) {
      context.handle(
        _methodMeta,
        method.isAcceptableOrUnknown(data['method']!, _methodMeta),
      );
    } else if (isInserting) {
      context.missing(_methodMeta);
    }
    if (data.containsKey('metric')) {
      context.handle(
        _metricMeta,
        metric.isAcceptableOrUnknown(data['metric']!, _metricMeta),
      );
    } else if (isInserting) {
      context.missing(_metricMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('success_value')) {
      context.handle(
        _successValueMeta,
        successValue.isAcceptableOrUnknown(
          data['success_value']!,
          _successValueMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_successValueMeta);
    }
    if (data.containsKey('stop_value')) {
      context.handle(
        _stopValueMeta,
        stopValue.isAcceptableOrUnknown(data['stop_value']!, _stopValueMeta),
      );
    } else if (isInserting) {
      context.missing(_stopValueMeta);
    }
    if (data.containsKey('result_value')) {
      context.handle(
        _resultValueMeta,
        resultValue.isAcceptableOrUnknown(
          data['result_value']!,
          _resultValueMeta,
        ),
      );
    }
    if (data.containsKey('result_source')) {
      context.handle(
        _resultSourceMeta,
        resultSource.isAcceptableOrUnknown(
          data['result_source']!,
          _resultSourceMeta,
        ),
      );
    }
    if (data.containsKey('result_ref')) {
      context.handle(
        _resultRefMeta,
        resultRef.isAcceptableOrUnknown(data['result_ref']!, _resultRefMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExperimentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExperimentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      hypothesisId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hypothesis_id'],
      )!,
      method: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method'],
      )!,
      metric: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metric'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      successValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}success_value'],
      )!,
      stopValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}stop_value'],
      )!,
      deadline: Experiments.$converterdeadline.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deadline'],
        )!,
      ),
      resultValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}result_value'],
      ),
      resultSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result_source'],
      ),
      resultRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result_ref'],
      ),
      resultRecordedAt: Experiments.$converterresultRecordedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}result_recorded_at'],
        ),
      ),
      createdAt: Experiments.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  Experiments createAlias(String alias) {
    return Experiments(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterdeadline =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterresultRecordedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime?, int?> $converterresultRecordedAtn =
      NullAwareTypeConverter.wrap($converterresultRecordedAt);
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMillisConverter();
  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(owner_id)REFERENCES users(id)',
    'FOREIGN KEY(hypothesis_id)REFERENCES hypotheses(id)',
    'CONSTRAINT experiments_method_len CHECK(length(trim(method)) BETWEEN 1 AND 280 AND method = trim(method))',
    'CONSTRAINT experiments_metric_len CHECK(length(trim(metric)) BETWEEN 1 AND 120 AND metric = trim(metric))',
    'CONSTRAINT experiments_unit_len CHECK(length(trim(unit)) BETWEEN 1 AND 40 AND unit = trim(unit))',
    'CONSTRAINT experiments_direction CHECK(direction IN (\'higher_is_better\', \'lower_is_better\'))',
    'CONSTRAINT experiments_success_value CHECK(typeof(success_value) = \'real\' AND success_value = success_value AND success_value BETWEEN -1000000000000000 AND 1000000000000000)',
    'CONSTRAINT experiments_stop_value CHECK(typeof(stop_value) = \'real\' AND stop_value = stop_value AND stop_value BETWEEN -1000000000000000 AND 1000000000000000)',
    'CONSTRAINT experiments_threshold_order CHECK((direction = \'higher_is_better\' AND stop_value < success_value)OR(direction = \'lower_is_better\' AND stop_value > success_value))',
    'CONSTRAINT experiments_created_at CHECK(typeof(created_at) = \'integer\')',
    'CONSTRAINT experiments_deadline CHECK(typeof(deadline) = \'integer\' AND deadline % 86400000 = 0 AND deadline >= created_at - created_at % 86400000)',
    'CONSTRAINT experiments_result_complete CHECK((result_value IS NULL)=(result_source IS NULL)AND(result_source IS NULL)=(result_recorded_at IS NULL))',
    'CONSTRAINT experiments_result_ref_needs_result CHECK(result_ref IS NULL OR result_recorded_at IS NOT NULL)',
    'CONSTRAINT experiments_result_value CHECK(result_value IS NULL OR(typeof(result_value) = \'real\' AND result_value = result_value AND result_value BETWEEN -1000000000000000 AND 1000000000000000))',
    'CONSTRAINT experiments_result_source CHECK(result_source IS NULL OR result_source IN (\'synthetic\', \'real\', \'unknown\'))',
    'CONSTRAINT experiments_result_real_ref CHECK(result_source IS NULL OR result_source <> \'real\' OR result_ref IS NOT NULL)',
    'CONSTRAINT experiments_result_ref_len CHECK(result_ref IS NULL OR(length(trim(result_ref)) BETWEEN 1 AND 500 AND result_ref = trim(result_ref)))',
    'CONSTRAINT experiments_result_recorded_at CHECK(result_recorded_at IS NULL OR(typeof(result_recorded_at) = \'integer\' AND result_recorded_at >= created_at))',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ExperimentRow extends DataClass implements Insertable<ExperimentRow> {
  final String id;
  final String ownerId;
  final String hypothesisId;
  final String method;
  final String metric;
  final String unit;
  final String direction;
  final double successValue;
  final double stopValue;
  final DateTime deadline;
  final double? resultValue;
  final String? resultSource;
  final String? resultRef;
  final DateTime? resultRecordedAt;
  final DateTime createdAt;
  const ExperimentRow({
    required this.id,
    required this.ownerId,
    required this.hypothesisId,
    required this.method,
    required this.metric,
    required this.unit,
    required this.direction,
    required this.successValue,
    required this.stopValue,
    required this.deadline,
    this.resultValue,
    this.resultSource,
    this.resultRef,
    this.resultRecordedAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['hypothesis_id'] = Variable<String>(hypothesisId);
    map['method'] = Variable<String>(method);
    map['metric'] = Variable<String>(metric);
    map['unit'] = Variable<String>(unit);
    map['direction'] = Variable<String>(direction);
    map['success_value'] = Variable<double>(successValue);
    map['stop_value'] = Variable<double>(stopValue);
    {
      map['deadline'] = Variable<int>(
        Experiments.$converterdeadline.toSql(deadline),
      );
    }
    if (!nullToAbsent || resultValue != null) {
      map['result_value'] = Variable<double>(resultValue);
    }
    if (!nullToAbsent || resultSource != null) {
      map['result_source'] = Variable<String>(resultSource);
    }
    if (!nullToAbsent || resultRef != null) {
      map['result_ref'] = Variable<String>(resultRef);
    }
    if (!nullToAbsent || resultRecordedAt != null) {
      map['result_recorded_at'] = Variable<int>(
        Experiments.$converterresultRecordedAtn.toSql(resultRecordedAt),
      );
    }
    {
      map['created_at'] = Variable<int>(
        Experiments.$convertercreatedAt.toSql(createdAt),
      );
    }
    return map;
  }

  ExperimentsCompanion toCompanion(bool nullToAbsent) {
    return ExperimentsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      hypothesisId: Value(hypothesisId),
      method: Value(method),
      metric: Value(metric),
      unit: Value(unit),
      direction: Value(direction),
      successValue: Value(successValue),
      stopValue: Value(stopValue),
      deadline: Value(deadline),
      resultValue: resultValue == null && nullToAbsent
          ? const Value.absent()
          : Value(resultValue),
      resultSource: resultSource == null && nullToAbsent
          ? const Value.absent()
          : Value(resultSource),
      resultRef: resultRef == null && nullToAbsent
          ? const Value.absent()
          : Value(resultRef),
      resultRecordedAt: resultRecordedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resultRecordedAt),
      createdAt: Value(createdAt),
    );
  }

  factory ExperimentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExperimentRow(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      hypothesisId: serializer.fromJson<String>(json['hypothesis_id']),
      method: serializer.fromJson<String>(json['method']),
      metric: serializer.fromJson<String>(json['metric']),
      unit: serializer.fromJson<String>(json['unit']),
      direction: serializer.fromJson<String>(json['direction']),
      successValue: serializer.fromJson<double>(json['success_value']),
      stopValue: serializer.fromJson<double>(json['stop_value']),
      deadline: serializer.fromJson<DateTime>(json['deadline']),
      resultValue: serializer.fromJson<double?>(json['result_value']),
      resultSource: serializer.fromJson<String?>(json['result_source']),
      resultRef: serializer.fromJson<String?>(json['result_ref']),
      resultRecordedAt: serializer.fromJson<DateTime?>(
        json['result_recorded_at'],
      ),
      createdAt: serializer.fromJson<DateTime>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'hypothesis_id': serializer.toJson<String>(hypothesisId),
      'method': serializer.toJson<String>(method),
      'metric': serializer.toJson<String>(metric),
      'unit': serializer.toJson<String>(unit),
      'direction': serializer.toJson<String>(direction),
      'success_value': serializer.toJson<double>(successValue),
      'stop_value': serializer.toJson<double>(stopValue),
      'deadline': serializer.toJson<DateTime>(deadline),
      'result_value': serializer.toJson<double?>(resultValue),
      'result_source': serializer.toJson<String?>(resultSource),
      'result_ref': serializer.toJson<String?>(resultRef),
      'result_recorded_at': serializer.toJson<DateTime?>(resultRecordedAt),
      'created_at': serializer.toJson<DateTime>(createdAt),
    };
  }

  ExperimentRow copyWith({
    String? id,
    String? ownerId,
    String? hypothesisId,
    String? method,
    String? metric,
    String? unit,
    String? direction,
    double? successValue,
    double? stopValue,
    DateTime? deadline,
    Value<double?> resultValue = const Value.absent(),
    Value<String?> resultSource = const Value.absent(),
    Value<String?> resultRef = const Value.absent(),
    Value<DateTime?> resultRecordedAt = const Value.absent(),
    DateTime? createdAt,
  }) => ExperimentRow(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    hypothesisId: hypothesisId ?? this.hypothesisId,
    method: method ?? this.method,
    metric: metric ?? this.metric,
    unit: unit ?? this.unit,
    direction: direction ?? this.direction,
    successValue: successValue ?? this.successValue,
    stopValue: stopValue ?? this.stopValue,
    deadline: deadline ?? this.deadline,
    resultValue: resultValue.present ? resultValue.value : this.resultValue,
    resultSource: resultSource.present ? resultSource.value : this.resultSource,
    resultRef: resultRef.present ? resultRef.value : this.resultRef,
    resultRecordedAt: resultRecordedAt.present
        ? resultRecordedAt.value
        : this.resultRecordedAt,
    createdAt: createdAt ?? this.createdAt,
  );
  ExperimentRow copyWithCompanion(ExperimentsCompanion data) {
    return ExperimentRow(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      hypothesisId: data.hypothesisId.present
          ? data.hypothesisId.value
          : this.hypothesisId,
      method: data.method.present ? data.method.value : this.method,
      metric: data.metric.present ? data.metric.value : this.metric,
      unit: data.unit.present ? data.unit.value : this.unit,
      direction: data.direction.present ? data.direction.value : this.direction,
      successValue: data.successValue.present
          ? data.successValue.value
          : this.successValue,
      stopValue: data.stopValue.present ? data.stopValue.value : this.stopValue,
      deadline: data.deadline.present ? data.deadline.value : this.deadline,
      resultValue: data.resultValue.present
          ? data.resultValue.value
          : this.resultValue,
      resultSource: data.resultSource.present
          ? data.resultSource.value
          : this.resultSource,
      resultRef: data.resultRef.present ? data.resultRef.value : this.resultRef,
      resultRecordedAt: data.resultRecordedAt.present
          ? data.resultRecordedAt.value
          : this.resultRecordedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExperimentRow(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('hypothesisId: $hypothesisId, ')
          ..write('method: $method, ')
          ..write('metric: $metric, ')
          ..write('unit: $unit, ')
          ..write('direction: $direction, ')
          ..write('successValue: $successValue, ')
          ..write('stopValue: $stopValue, ')
          ..write('deadline: $deadline, ')
          ..write('resultValue: $resultValue, ')
          ..write('resultSource: $resultSource, ')
          ..write('resultRef: $resultRef, ')
          ..write('resultRecordedAt: $resultRecordedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    hypothesisId,
    method,
    metric,
    unit,
    direction,
    successValue,
    stopValue,
    deadline,
    resultValue,
    resultSource,
    resultRef,
    resultRecordedAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExperimentRow &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.hypothesisId == this.hypothesisId &&
          other.method == this.method &&
          other.metric == this.metric &&
          other.unit == this.unit &&
          other.direction == this.direction &&
          other.successValue == this.successValue &&
          other.stopValue == this.stopValue &&
          other.deadline == this.deadline &&
          other.resultValue == this.resultValue &&
          other.resultSource == this.resultSource &&
          other.resultRef == this.resultRef &&
          other.resultRecordedAt == this.resultRecordedAt &&
          other.createdAt == this.createdAt);
}

class ExperimentsCompanion extends UpdateCompanion<ExperimentRow> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> hypothesisId;
  final Value<String> method;
  final Value<String> metric;
  final Value<String> unit;
  final Value<String> direction;
  final Value<double> successValue;
  final Value<double> stopValue;
  final Value<DateTime> deadline;
  final Value<double?> resultValue;
  final Value<String?> resultSource;
  final Value<String?> resultRef;
  final Value<DateTime?> resultRecordedAt;
  final Value<DateTime> createdAt;
  const ExperimentsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.hypothesisId = const Value.absent(),
    this.method = const Value.absent(),
    this.metric = const Value.absent(),
    this.unit = const Value.absent(),
    this.direction = const Value.absent(),
    this.successValue = const Value.absent(),
    this.stopValue = const Value.absent(),
    this.deadline = const Value.absent(),
    this.resultValue = const Value.absent(),
    this.resultSource = const Value.absent(),
    this.resultRef = const Value.absent(),
    this.resultRecordedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ExperimentsCompanion.insert({
    required String id,
    required String ownerId,
    required String hypothesisId,
    required String method,
    required String metric,
    required String unit,
    required String direction,
    required double successValue,
    required double stopValue,
    required DateTime deadline,
    this.resultValue = const Value.absent(),
    this.resultSource = const Value.absent(),
    this.resultRef = const Value.absent(),
    this.resultRecordedAt = const Value.absent(),
    required DateTime createdAt,
  }) : id = Value(id),
       ownerId = Value(ownerId),
       hypothesisId = Value(hypothesisId),
       method = Value(method),
       metric = Value(metric),
       unit = Value(unit),
       direction = Value(direction),
       successValue = Value(successValue),
       stopValue = Value(stopValue),
       deadline = Value(deadline),
       createdAt = Value(createdAt);
  static Insertable<ExperimentRow> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? hypothesisId,
    Expression<String>? method,
    Expression<String>? metric,
    Expression<String>? unit,
    Expression<String>? direction,
    Expression<double>? successValue,
    Expression<double>? stopValue,
    Expression<int>? deadline,
    Expression<double>? resultValue,
    Expression<String>? resultSource,
    Expression<String>? resultRef,
    Expression<int>? resultRecordedAt,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (hypothesisId != null) 'hypothesis_id': hypothesisId,
      if (method != null) 'method': method,
      if (metric != null) 'metric': metric,
      if (unit != null) 'unit': unit,
      if (direction != null) 'direction': direction,
      if (successValue != null) 'success_value': successValue,
      if (stopValue != null) 'stop_value': stopValue,
      if (deadline != null) 'deadline': deadline,
      if (resultValue != null) 'result_value': resultValue,
      if (resultSource != null) 'result_source': resultSource,
      if (resultRef != null) 'result_ref': resultRef,
      if (resultRecordedAt != null) 'result_recorded_at': resultRecordedAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ExperimentsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? hypothesisId,
    Value<String>? method,
    Value<String>? metric,
    Value<String>? unit,
    Value<String>? direction,
    Value<double>? successValue,
    Value<double>? stopValue,
    Value<DateTime>? deadline,
    Value<double?>? resultValue,
    Value<String?>? resultSource,
    Value<String?>? resultRef,
    Value<DateTime?>? resultRecordedAt,
    Value<DateTime>? createdAt,
  }) {
    return ExperimentsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      hypothesisId: hypothesisId ?? this.hypothesisId,
      method: method ?? this.method,
      metric: metric ?? this.metric,
      unit: unit ?? this.unit,
      direction: direction ?? this.direction,
      successValue: successValue ?? this.successValue,
      stopValue: stopValue ?? this.stopValue,
      deadline: deadline ?? this.deadline,
      resultValue: resultValue ?? this.resultValue,
      resultSource: resultSource ?? this.resultSource,
      resultRef: resultRef ?? this.resultRef,
      resultRecordedAt: resultRecordedAt ?? this.resultRecordedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (hypothesisId.present) {
      map['hypothesis_id'] = Variable<String>(hypothesisId.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (metric.present) {
      map['metric'] = Variable<String>(metric.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (successValue.present) {
      map['success_value'] = Variable<double>(successValue.value);
    }
    if (stopValue.present) {
      map['stop_value'] = Variable<double>(stopValue.value);
    }
    if (deadline.present) {
      map['deadline'] = Variable<int>(
        Experiments.$converterdeadline.toSql(deadline.value),
      );
    }
    if (resultValue.present) {
      map['result_value'] = Variable<double>(resultValue.value);
    }
    if (resultSource.present) {
      map['result_source'] = Variable<String>(resultSource.value);
    }
    if (resultRef.present) {
      map['result_ref'] = Variable<String>(resultRef.value);
    }
    if (resultRecordedAt.present) {
      map['result_recorded_at'] = Variable<int>(
        Experiments.$converterresultRecordedAtn.toSql(resultRecordedAt.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        Experiments.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExperimentsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('hypothesisId: $hypothesisId, ')
          ..write('method: $method, ')
          ..write('metric: $metric, ')
          ..write('unit: $unit, ')
          ..write('direction: $direction, ')
          ..write('successValue: $successValue, ')
          ..write('stopValue: $stopValue, ')
          ..write('deadline: $deadline, ')
          ..write('resultValue: $resultValue, ')
          ..write('resultSource: $resultSource, ')
          ..write('resultRef: $resultRef, ')
          ..write('resultRecordedAt: $resultRecordedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class ExperimentDecisions extends Table
    with TableInfo<ExperimentDecisions, ExperimentDecisionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ExperimentDecisions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _experimentIdMeta = const VerificationMeta(
    'experimentId',
  );
  late final GeneratedColumn<String> experimentId = GeneratedColumn<String>(
    'experiment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _decisionMeta = const VerificationMeta(
    'decision',
  );
  late final GeneratedColumn<String> decision = GeneratedColumn<String>(
    'decision',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _rationaleMeta = const VerificationMeta(
    'rationale',
  );
  late final GeneratedColumn<String> rationale = GeneratedColumn<String>(
    'rationale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _evidenceIdMeta = const VerificationMeta(
    'evidenceId',
  );
  late final GeneratedColumn<String> evidenceId = GeneratedColumn<String>(
    'evidence_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _pivotHypothesisIdMeta = const VerificationMeta(
    'pivotHypothesisId',
  );
  late final GeneratedColumn<String> pivotHypothesisId =
      GeneratedColumn<String>(
        'pivot_hypothesis_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  late final GeneratedColumnWithTypeConverter<DateTime, int> decidedAt =
      GeneratedColumn<int>(
        'decided_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      ).withConverter<DateTime>(ExperimentDecisions.$converterdecidedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ownerId,
    experimentId,
    decision,
    rationale,
    evidenceId,
    pivotHypothesisId,
    decidedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'experiment_decisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExperimentDecisionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('experiment_id')) {
      context.handle(
        _experimentIdMeta,
        experimentId.isAcceptableOrUnknown(
          data['experiment_id']!,
          _experimentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_experimentIdMeta);
    }
    if (data.containsKey('decision')) {
      context.handle(
        _decisionMeta,
        decision.isAcceptableOrUnknown(data['decision']!, _decisionMeta),
      );
    } else if (isInserting) {
      context.missing(_decisionMeta);
    }
    if (data.containsKey('rationale')) {
      context.handle(
        _rationaleMeta,
        rationale.isAcceptableOrUnknown(data['rationale']!, _rationaleMeta),
      );
    } else if (isInserting) {
      context.missing(_rationaleMeta);
    }
    if (data.containsKey('evidence_id')) {
      context.handle(
        _evidenceIdMeta,
        evidenceId.isAcceptableOrUnknown(data['evidence_id']!, _evidenceIdMeta),
      );
    }
    if (data.containsKey('pivot_hypothesis_id')) {
      context.handle(
        _pivotHypothesisIdMeta,
        pivotHypothesisId.isAcceptableOrUnknown(
          data['pivot_hypothesis_id']!,
          _pivotHypothesisIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {experimentId},
  ];
  @override
  ExperimentDecisionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExperimentDecisionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      experimentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}experiment_id'],
      )!,
      decision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decision'],
      )!,
      rationale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rationale'],
      )!,
      evidenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence_id'],
      ),
      pivotHypothesisId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pivot_hypothesis_id'],
      ),
      decidedAt: ExperimentDecisions.$converterdecidedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}decided_at'],
        )!,
      ),
    );
  }

  @override
  ExperimentDecisions createAlias(String alias) {
    return ExperimentDecisions(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterdecidedAt =
      const UtcMillisConverter();
  @override
  bool get withoutRowId => true;
  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(owner_id)REFERENCES users(id)',
    'FOREIGN KEY(experiment_id)REFERENCES experiments(id)',
    'FOREIGN KEY(evidence_id)REFERENCES idea_evidence(id)',
    'FOREIGN KEY(pivot_hypothesis_id)REFERENCES hypotheses(id)',
    'CONSTRAINT experiment_decisions_one UNIQUE(experiment_id)',
    'CONSTRAINT experiment_decisions_decision CHECK(decision IN (\'go\', \'pivot\', \'stop\', \'risk_proceed\'))',
    'CONSTRAINT experiment_decisions_rationale_len CHECK(length(trim(rationale)) BETWEEN 1 AND 500 AND rationale = trim(rationale))',
    'CONSTRAINT experiment_decisions_evidence CHECK((decision = \'go\')=(evidence_id IS NOT NULL))',
    'CONSTRAINT experiment_decisions_pivot CHECK((decision = \'pivot\')=(pivot_hypothesis_id IS NOT NULL))',
    'CONSTRAINT experiment_decisions_decided_at CHECK(typeof(decided_at) = \'integer\')',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ExperimentDecisionRow extends DataClass
    implements Insertable<ExperimentDecisionRow> {
  final String id;
  final String ownerId;
  final String experimentId;
  final String decision;
  final String rationale;
  final String? evidenceId;
  final String? pivotHypothesisId;
  final DateTime decidedAt;
  const ExperimentDecisionRow({
    required this.id,
    required this.ownerId,
    required this.experimentId,
    required this.decision,
    required this.rationale,
    this.evidenceId,
    this.pivotHypothesisId,
    required this.decidedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['experiment_id'] = Variable<String>(experimentId);
    map['decision'] = Variable<String>(decision);
    map['rationale'] = Variable<String>(rationale);
    if (!nullToAbsent || evidenceId != null) {
      map['evidence_id'] = Variable<String>(evidenceId);
    }
    if (!nullToAbsent || pivotHypothesisId != null) {
      map['pivot_hypothesis_id'] = Variable<String>(pivotHypothesisId);
    }
    {
      map['decided_at'] = Variable<int>(
        ExperimentDecisions.$converterdecidedAt.toSql(decidedAt),
      );
    }
    return map;
  }

  ExperimentDecisionsCompanion toCompanion(bool nullToAbsent) {
    return ExperimentDecisionsCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      experimentId: Value(experimentId),
      decision: Value(decision),
      rationale: Value(rationale),
      evidenceId: evidenceId == null && nullToAbsent
          ? const Value.absent()
          : Value(evidenceId),
      pivotHypothesisId: pivotHypothesisId == null && nullToAbsent
          ? const Value.absent()
          : Value(pivotHypothesisId),
      decidedAt: Value(decidedAt),
    );
  }

  factory ExperimentDecisionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExperimentDecisionRow(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['owner_id']),
      experimentId: serializer.fromJson<String>(json['experiment_id']),
      decision: serializer.fromJson<String>(json['decision']),
      rationale: serializer.fromJson<String>(json['rationale']),
      evidenceId: serializer.fromJson<String?>(json['evidence_id']),
      pivotHypothesisId: serializer.fromJson<String?>(
        json['pivot_hypothesis_id'],
      ),
      decidedAt: serializer.fromJson<DateTime>(json['decided_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'owner_id': serializer.toJson<String>(ownerId),
      'experiment_id': serializer.toJson<String>(experimentId),
      'decision': serializer.toJson<String>(decision),
      'rationale': serializer.toJson<String>(rationale),
      'evidence_id': serializer.toJson<String?>(evidenceId),
      'pivot_hypothesis_id': serializer.toJson<String?>(pivotHypothesisId),
      'decided_at': serializer.toJson<DateTime>(decidedAt),
    };
  }

  ExperimentDecisionRow copyWith({
    String? id,
    String? ownerId,
    String? experimentId,
    String? decision,
    String? rationale,
    Value<String?> evidenceId = const Value.absent(),
    Value<String?> pivotHypothesisId = const Value.absent(),
    DateTime? decidedAt,
  }) => ExperimentDecisionRow(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    experimentId: experimentId ?? this.experimentId,
    decision: decision ?? this.decision,
    rationale: rationale ?? this.rationale,
    evidenceId: evidenceId.present ? evidenceId.value : this.evidenceId,
    pivotHypothesisId: pivotHypothesisId.present
        ? pivotHypothesisId.value
        : this.pivotHypothesisId,
    decidedAt: decidedAt ?? this.decidedAt,
  );
  ExperimentDecisionRow copyWithCompanion(ExperimentDecisionsCompanion data) {
    return ExperimentDecisionRow(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      experimentId: data.experimentId.present
          ? data.experimentId.value
          : this.experimentId,
      decision: data.decision.present ? data.decision.value : this.decision,
      rationale: data.rationale.present ? data.rationale.value : this.rationale,
      evidenceId: data.evidenceId.present
          ? data.evidenceId.value
          : this.evidenceId,
      pivotHypothesisId: data.pivotHypothesisId.present
          ? data.pivotHypothesisId.value
          : this.pivotHypothesisId,
      decidedAt: data.decidedAt.present ? data.decidedAt.value : this.decidedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExperimentDecisionRow(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('experimentId: $experimentId, ')
          ..write('decision: $decision, ')
          ..write('rationale: $rationale, ')
          ..write('evidenceId: $evidenceId, ')
          ..write('pivotHypothesisId: $pivotHypothesisId, ')
          ..write('decidedAt: $decidedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    experimentId,
    decision,
    rationale,
    evidenceId,
    pivotHypothesisId,
    decidedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExperimentDecisionRow &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.experimentId == this.experimentId &&
          other.decision == this.decision &&
          other.rationale == this.rationale &&
          other.evidenceId == this.evidenceId &&
          other.pivotHypothesisId == this.pivotHypothesisId &&
          other.decidedAt == this.decidedAt);
}

class ExperimentDecisionsCompanion
    extends UpdateCompanion<ExperimentDecisionRow> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> experimentId;
  final Value<String> decision;
  final Value<String> rationale;
  final Value<String?> evidenceId;
  final Value<String?> pivotHypothesisId;
  final Value<DateTime> decidedAt;
  const ExperimentDecisionsCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.experimentId = const Value.absent(),
    this.decision = const Value.absent(),
    this.rationale = const Value.absent(),
    this.evidenceId = const Value.absent(),
    this.pivotHypothesisId = const Value.absent(),
    this.decidedAt = const Value.absent(),
  });
  ExperimentDecisionsCompanion.insert({
    required String id,
    required String ownerId,
    required String experimentId,
    required String decision,
    required String rationale,
    this.evidenceId = const Value.absent(),
    this.pivotHypothesisId = const Value.absent(),
    required DateTime decidedAt,
  }) : id = Value(id),
       ownerId = Value(ownerId),
       experimentId = Value(experimentId),
       decision = Value(decision),
       rationale = Value(rationale),
       decidedAt = Value(decidedAt);
  static Insertable<ExperimentDecisionRow> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? experimentId,
    Expression<String>? decision,
    Expression<String>? rationale,
    Expression<String>? evidenceId,
    Expression<String>? pivotHypothesisId,
    Expression<int>? decidedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (experimentId != null) 'experiment_id': experimentId,
      if (decision != null) 'decision': decision,
      if (rationale != null) 'rationale': rationale,
      if (evidenceId != null) 'evidence_id': evidenceId,
      if (pivotHypothesisId != null) 'pivot_hypothesis_id': pivotHypothesisId,
      if (decidedAt != null) 'decided_at': decidedAt,
    });
  }

  ExperimentDecisionsCompanion copyWith({
    Value<String>? id,
    Value<String>? ownerId,
    Value<String>? experimentId,
    Value<String>? decision,
    Value<String>? rationale,
    Value<String?>? evidenceId,
    Value<String?>? pivotHypothesisId,
    Value<DateTime>? decidedAt,
  }) {
    return ExperimentDecisionsCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      experimentId: experimentId ?? this.experimentId,
      decision: decision ?? this.decision,
      rationale: rationale ?? this.rationale,
      evidenceId: evidenceId ?? this.evidenceId,
      pivotHypothesisId: pivotHypothesisId ?? this.pivotHypothesisId,
      decidedAt: decidedAt ?? this.decidedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (experimentId.present) {
      map['experiment_id'] = Variable<String>(experimentId.value);
    }
    if (decision.present) {
      map['decision'] = Variable<String>(decision.value);
    }
    if (rationale.present) {
      map['rationale'] = Variable<String>(rationale.value);
    }
    if (evidenceId.present) {
      map['evidence_id'] = Variable<String>(evidenceId.value);
    }
    if (pivotHypothesisId.present) {
      map['pivot_hypothesis_id'] = Variable<String>(pivotHypothesisId.value);
    }
    if (decidedAt.present) {
      map['decided_at'] = Variable<int>(
        ExperimentDecisions.$converterdecidedAt.toSql(decidedAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExperimentDecisionsCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('experimentId: $experimentId, ')
          ..write('decision: $decision, ')
          ..write('rationale: $rationale, ')
          ..write('evidenceId: $evidenceId, ')
          ..write('pivotHypothesisId: $pivotHypothesisId, ')
          ..write('decidedAt: $decidedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final Users users = Users(this);
  late final Ideas ideas = Ideas(this);
  late final Index ideasOwnerStatusIdx = Index(
    'ideas_owner_status_idx',
    'CREATE INDEX ideas_owner_status_idx ON ideas (owner_id, status)',
  );
  late final Decisions decisions = Decisions(this);
  late final Index decisionsOwnerIdeaIdx = Index(
    'decisions_owner_idea_idx',
    'CREATE INDEX decisions_owner_idea_idx ON decisions (owner_id, idea_id)',
  );
  late final Events events = Events(this);
  late final Index eventsOwnerCreatedIdx = Index(
    'events_owner_created_idx',
    'CREATE INDEX events_owner_created_idx ON events (owner_id, created_at)',
  );
  late final Trigger eventsNoUpdate = Trigger(
    'CREATE TRIGGER events_no_update BEFORE UPDATE ON events BEGIN SELECT RAISE (ABORT, \'events are append-only\');END',
    'events_no_update',
  );
  late final Trigger eventsNoDelete = Trigger(
    'CREATE TRIGGER events_no_delete BEFORE DELETE ON events BEGIN SELECT RAISE (ABORT, \'events are append-only\');END',
    'events_no_delete',
  );
  late final Suggestions suggestions = Suggestions(this);
  late final Index suggestionsOwnerIdeaStatusIdx = Index(
    'suggestions_owner_idea_status_idx',
    'CREATE INDEX suggestions_owner_idea_status_idx ON suggestions (owner_id, idea_id, status)',
  );
  late final IdeaEvidence ideaEvidence = IdeaEvidence(this);
  late final Index ideaEvidenceOwnerIdeaIdx = Index(
    'idea_evidence_owner_idea_idx',
    'CREATE INDEX idea_evidence_owner_idea_idx ON idea_evidence (owner_id, idea_id)',
  );
  late final Hypotheses hypotheses = Hypotheses(this);
  late final Index hypothesesOwnerIdeaIdx = Index(
    'hypotheses_owner_idea_idx',
    'CREATE INDEX hypotheses_owner_idea_idx ON hypotheses (owner_id, idea_id)',
  );
  late final Experiments experiments = Experiments(this);
  late final Index experimentsOwnerHypothesisIdx = Index(
    'experiments_owner_hypothesis_idx',
    'CREATE INDEX experiments_owner_hypothesis_idx ON experiments (owner_id, hypothesis_id)',
  );
  late final Trigger hypothesesNoUpdate = Trigger(
    'CREATE TRIGGER hypotheses_no_update BEFORE UPDATE ON hypotheses BEGIN SELECT RAISE (ABORT, \'hypotheses are immutable\');END',
    'hypotheses_no_update',
  );
  late final Trigger hypothesesNoDelete = Trigger(
    'CREATE TRIGGER hypotheses_no_delete BEFORE DELETE ON hypotheses BEGIN SELECT RAISE (ABORT, \'hypotheses are immutable\');END',
    'hypotheses_no_delete',
  );
  late final Trigger hypothesesNoReinsert = Trigger(
    'CREATE TRIGGER hypotheses_no_reinsert BEFORE INSERT ON hypotheses WHEN EXISTS (SELECT 1 FROM hypotheses WHERE id = NEW.id) BEGIN SELECT RAISE (ABORT, \'hypotheses are immutable\');END',
    'hypotheses_no_reinsert',
  );
  late final Trigger hypothesesOwnerChain = Trigger(
    'CREATE TRIGGER hypotheses_owner_chain BEFORE INSERT ON hypotheses WHEN NEW.owner_id IS NULL OR NOT EXISTS (SELECT 1 FROM ideas WHERE id = NEW.idea_id AND owner_id = NEW.owner_id) BEGIN SELECT RAISE (ABORT, \'hypothesis owner chain\');END',
    'hypotheses_owner_chain',
  );
  late final Trigger experimentsNoDelete = Trigger(
    'CREATE TRIGGER experiments_no_delete BEFORE DELETE ON experiments BEGIN SELECT RAISE (ABORT, \'experiments are immutable\');END',
    'experiments_no_delete',
  );
  late final Trigger experimentsNoReinsert = Trigger(
    'CREATE TRIGGER experiments_no_reinsert BEFORE INSERT ON experiments WHEN EXISTS (SELECT 1 FROM experiments WHERE id = NEW.id) BEGIN SELECT RAISE (ABORT, \'experiments are immutable\');END',
    'experiments_no_reinsert',
  );
  late final Trigger experimentsOwnerChain = Trigger(
    'CREATE TRIGGER experiments_owner_chain BEFORE INSERT ON experiments WHEN NEW.owner_id IS NULL OR NOT EXISTS (SELECT 1 FROM hypotheses WHERE id = NEW.hypothesis_id AND owner_id = NEW.owner_id) BEGIN SELECT RAISE (ABORT, \'experiment owner chain\');END',
    'experiments_owner_chain',
  );
  late final Trigger experimentsInsertEmpty = Trigger(
    'CREATE TRIGGER experiments_insert_empty BEFORE INSERT ON experiments WHEN NEW.result_value IS NOT NULL OR NEW.result_source IS NOT NULL OR NEW.result_ref IS NOT NULL OR NEW.result_recorded_at IS NOT NULL BEGIN SELECT RAISE (ABORT, \'experiment result is written once\');END',
    'experiments_insert_empty',
  );
  late final Trigger experimentsResultOnce = Trigger(
    'CREATE TRIGGER experiments_result_once BEFORE UPDATE ON experiments WHEN NOT(OLD.result_recorded_at IS NULL AND NEW.result_recorded_at IS NOT NULL AND NEW.result_value IS NOT NULL AND NEW.result_source IS NOT NULL AND NEW.id IS OLD.id AND NEW.owner_id IS OLD.owner_id AND NEW.hypothesis_id IS OLD.hypothesis_id AND NEW.method IS OLD.method AND NEW.metric IS OLD.metric AND NEW.unit IS OLD.unit AND NEW.direction IS OLD.direction AND NEW.success_value IS OLD.success_value AND NEW.stop_value IS OLD.stop_value AND NEW.deadline IS OLD.deadline AND NEW.created_at IS OLD.created_at)BEGIN SELECT RAISE (ABORT, \'experiment result is written once\');END',
    'experiments_result_once',
  );
  late final ExperimentDecisions experimentDecisions = ExperimentDecisions(
    this,
  );
  late final Index experimentDecisionsOwnerExperimentIdx = Index(
    'experiment_decisions_owner_experiment_idx',
    'CREATE INDEX experiment_decisions_owner_experiment_idx ON experiment_decisions (owner_id, experiment_id)',
  );
  late final Trigger experimentDecisionsNoUpdate = Trigger(
    'CREATE TRIGGER experiment_decisions_no_update BEFORE UPDATE ON experiment_decisions BEGIN SELECT RAISE (ABORT, \'experiment decisions are immutable\');END',
    'experiment_decisions_no_update',
  );
  late final Trigger experimentDecisionsNoDelete = Trigger(
    'CREATE TRIGGER experiment_decisions_no_delete BEFORE DELETE ON experiment_decisions BEGIN SELECT RAISE (ABORT, \'experiment decisions are immutable\');END',
    'experiment_decisions_no_delete',
  );
  late final Trigger experimentDecisionsNoReinsert = Trigger(
    'CREATE TRIGGER experiment_decisions_no_reinsert BEFORE INSERT ON experiment_decisions WHEN EXISTS (SELECT 1 FROM experiment_decisions WHERE id = NEW.id) BEGIN SELECT RAISE (ABORT, \'experiment decisions are immutable\');END',
    'experiment_decisions_no_reinsert',
  );
  late final Trigger experimentDecisionsOnePerExperiment = Trigger(
    'CREATE TRIGGER experiment_decisions_one_per_experiment BEFORE INSERT ON experiment_decisions WHEN EXISTS (SELECT 1 FROM experiment_decisions WHERE experiment_id = NEW.experiment_id) BEGIN SELECT RAISE (ABORT, \'one decision per experiment\');END',
    'experiment_decisions_one_per_experiment',
  );
  late final Trigger experimentDecisionsOwnerChain = Trigger(
    'CREATE TRIGGER experiment_decisions_owner_chain BEFORE INSERT ON experiment_decisions WHEN NEW.owner_id IS NULL OR NOT EXISTS (SELECT 1 FROM experiments WHERE id = NEW.experiment_id AND owner_id = NEW.owner_id) BEGIN SELECT RAISE (ABORT, \'decision owner chain\');END',
    'experiment_decisions_owner_chain',
  );
  late final Trigger experimentDecisionsTimeOrder = Trigger(
    'CREATE TRIGGER experiment_decisions_time_order BEFORE INSERT ON experiment_decisions WHEN EXISTS (SELECT 1 FROM experiments AS e WHERE e.id = NEW.experiment_id AND(NEW.decided_at < e.created_at OR(NEW.decision IN (\'go\', \'pivot\') AND NEW.decided_at < e.result_recorded_at))) BEGIN SELECT RAISE (ABORT, \'decision time order\');END',
    'experiment_decisions_time_order',
  );
  late final Trigger experimentDecisionsNeedsResult = Trigger(
    'CREATE TRIGGER experiment_decisions_needs_result BEFORE INSERT ON experiment_decisions WHEN NEW.decision IN (\'go\', \'pivot\') AND NOT EXISTS (SELECT 1 FROM experiments WHERE id = NEW.experiment_id AND result_recorded_at IS NOT NULL) BEGIN SELECT RAISE (ABORT, \'decision needs result\');END',
    'experiment_decisions_needs_result',
  );
  late final Trigger experimentDecisionsGoGate = Trigger(
    'CREATE TRIGGER experiment_decisions_go_gate BEFORE INSERT ON experiment_decisions WHEN NEW.decision = \'go\' AND NOT EXISTS (SELECT 1 FROM experiments AS e JOIN hypotheses AS h ON h.id = e.hypothesis_id AND h.owner_id = e.owner_id JOIN ideas AS i ON i.id = h.idea_id AND i.owner_id = e.owner_id JOIN idea_evidence AS v ON v.id = NEW.evidence_id AND v.owner_id = e.owner_id AND v.idea_id = i.id WHERE e.id = NEW.experiment_id AND e.owner_id = NEW.owner_id AND e.result_recorded_at IS NOT NULL AND e.result_source = \'real\' AND e.result_ref IS NOT NULL AND((e.direction = \'higher_is_better\' AND e.result_value >= e.success_value)OR(e.direction = \'lower_is_better\' AND e.result_value <= e.success_value))AND i.status = \'go\' AND v.kind = \'manual\' AND v.polarity = \'supports\' AND v.strength IN (\'medium\', \'strong\') AND v.observed_at <= NEW.decided_at) BEGIN SELECT RAISE (ABORT, \'decision go gate\');END',
    'experiment_decisions_go_gate',
  );
  late final Trigger experimentDecisionsPivotChain = Trigger(
    'CREATE TRIGGER experiment_decisions_pivot_chain BEFORE INSERT ON experiment_decisions WHEN NEW.decision = \'pivot\' AND NOT EXISTS (SELECT 1 FROM experiments AS e JOIN hypotheses AS h ON h.id = e.hypothesis_id AND h.owner_id = e.owner_id JOIN hypotheses AS p ON p.id = NEW.pivot_hypothesis_id AND p.owner_id = e.owner_id AND p.idea_id = h.idea_id WHERE e.id = NEW.experiment_id AND e.owner_id = NEW.owner_id AND p.id <> h.id) BEGIN SELECT RAISE (ABORT, \'decision pivot chain\');END',
    'experiment_decisions_pivot_chain',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    users,
    ideas,
    ideasOwnerStatusIdx,
    decisions,
    decisionsOwnerIdeaIdx,
    events,
    eventsOwnerCreatedIdx,
    eventsNoUpdate,
    eventsNoDelete,
    suggestions,
    suggestionsOwnerIdeaStatusIdx,
    ideaEvidence,
    ideaEvidenceOwnerIdeaIdx,
    hypotheses,
    hypothesesOwnerIdeaIdx,
    experiments,
    experimentsOwnerHypothesisIdx,
    hypothesesNoUpdate,
    hypothesesNoDelete,
    hypothesesNoReinsert,
    hypothesesOwnerChain,
    experimentsNoDelete,
    experimentsNoReinsert,
    experimentsOwnerChain,
    experimentsInsertEmpty,
    experimentsResultOnce,
    experimentDecisions,
    experimentDecisionsOwnerExperimentIdx,
    experimentDecisionsNoUpdate,
    experimentDecisionsNoDelete,
    experimentDecisionsNoReinsert,
    experimentDecisionsOnePerExperiment,
    experimentDecisionsOwnerChain,
    experimentDecisionsTimeOrder,
    experimentDecisionsNeedsResult,
    experimentDecisionsGoGate,
    experimentDecisionsPivotChain,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'events',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'events',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'hypotheses',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'hypotheses',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'hypotheses',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'hypotheses',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiments',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiments',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiments',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiments',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiments',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiment_decisions',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiment_decisions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiment_decisions',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiment_decisions',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiment_decisions',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiment_decisions',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiment_decisions',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiment_decisions',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'experiment_decisions',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
  ]);
}

typedef $UsersCreateCompanionBuilder = UsersCompanion Function({
  required String id,
  required String name,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $UsersUpdateCompanionBuilder = UsersCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $UsersFilterComposer extends Composer<_$AppDatabase, Users> {
  $UsersFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $UsersOrderingComposer extends Composer<_$AppDatabase, Users> {
  $UsersOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $UsersAnnotationComposer extends Composer<_$AppDatabase, Users> {
  $UsersAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $UsersTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Users,
          UserRow,
          $UsersFilterComposer,
          $UsersOrderingComposer,
          $UsersAnnotationComposer,
          $UsersCreateCompanionBuilder,
          $UsersUpdateCompanionBuilder,
          (UserRow, BaseReferences<_$AppDatabase, Users, UserRow>),
          UserRow,
          PrefetchHooks Function()
        > {
  $UsersTableManager(_$AppDatabase db, Users table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UsersFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UsersOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UsersAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsersCompanion(
                id: id,
                name: name,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => UsersCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Users, UserRow>(table),
                  BaseReferences<_$AppDatabase, Users, UserRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $UsersProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Users,
      UserRow,
      $UsersFilterComposer,
      $UsersOrderingComposer,
      $UsersAnnotationComposer,
      $UsersCreateCompanionBuilder,
      $UsersUpdateCompanionBuilder,
      (UserRow, BaseReferences<_$AppDatabase, Users, UserRow>),
      UserRow,
      PrefetchHooks Function()
    >;
typedef $IdeasCreateCompanionBuilder = IdeasCompanion Function({
  required String id,
  required String ownerId,
  required String title,
  Value<String> pitch,
  required int importance,
  Value<String> status,
  Value<DateTime?> revisitAt,
  Value<String?> projectId,
  required DateTime createdAt,
  required DateTime pooledAt,
  Value<DateTime?> researchStartedAt,
  Value<DateTime?> decidedAt,
  Value<int> rowid,
});
typedef $IdeasUpdateCompanionBuilder = IdeasCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> title,
  Value<String> pitch,
  Value<int> importance,
  Value<String> status,
  Value<DateTime?> revisitAt,
  Value<String?> projectId,
  Value<DateTime> createdAt,
  Value<DateTime> pooledAt,
  Value<DateTime?> researchStartedAt,
  Value<DateTime?> decidedAt,
  Value<int> rowid,
});

class $IdeasFilterComposer extends Composer<_$AppDatabase, Ideas> {
  $IdeasFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pitch => $composableBuilder(
    column: $table.pitch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get importance => $composableBuilder(
    column: $table.importance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get revisitAt =>
      $composableBuilder(
        column: $table.revisitAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get pooledAt =>
      $composableBuilder(
        column: $table.pooledAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int>
  get researchStartedAt => $composableBuilder(
    column: $table.researchStartedAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get decidedAt =>
      $composableBuilder(
        column: $table.decidedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $IdeasOrderingComposer extends Composer<_$AppDatabase, Ideas> {
  $IdeasOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pitch => $composableBuilder(
    column: $table.pitch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get importance => $composableBuilder(
    column: $table.importance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revisitAt => $composableBuilder(
    column: $table.revisitAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pooledAt => $composableBuilder(
    column: $table.pooledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get researchStartedAt => $composableBuilder(
    column: $table.researchStartedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get decidedAt => $composableBuilder(
    column: $table.decidedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $IdeasAnnotationComposer extends Composer<_$AppDatabase, Ideas> {
  $IdeasAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get pitch =>
      $composableBuilder(column: $table.pitch, builder: (column) => column);

  GeneratedColumn<int> get importance => $composableBuilder(
    column: $table.importance,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get revisitAt =>
      $composableBuilder(column: $table.revisitAt, builder: (column) => column);

  GeneratedColumn<String> get projectId =>
      $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get pooledAt =>
      $composableBuilder(column: $table.pooledAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get researchStartedAt =>
      $composableBuilder(
        column: $table.researchStartedAt,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<DateTime?, int> get decidedAt =>
      $composableBuilder(column: $table.decidedAt, builder: (column) => column);
}

class $IdeasTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Ideas,
          IdeaRow,
          $IdeasFilterComposer,
          $IdeasOrderingComposer,
          $IdeasAnnotationComposer,
          $IdeasCreateCompanionBuilder,
          $IdeasUpdateCompanionBuilder,
          (IdeaRow, BaseReferences<_$AppDatabase, Ideas, IdeaRow>),
          IdeaRow,
          PrefetchHooks Function()
        > {
  $IdeasTableManager(_$AppDatabase db, Ideas table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $IdeasFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $IdeasOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $IdeasAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> pitch = const Value.absent(),
                Value<int> importance = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> revisitAt = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> pooledAt = const Value.absent(),
                Value<DateTime?> researchStartedAt = const Value.absent(),
                Value<DateTime?> decidedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IdeasCompanion(
                id: id,
                ownerId: ownerId,
                title: title,
                pitch: pitch,
                importance: importance,
                status: status,
                revisitAt: revisitAt,
                projectId: projectId,
                createdAt: createdAt,
                pooledAt: pooledAt,
                researchStartedAt: researchStartedAt,
                decidedAt: decidedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String title,
                Value<String> pitch = const Value.absent(),
                required int importance,
                Value<String> status = const Value.absent(),
                Value<DateTime?> revisitAt = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                required DateTime createdAt,
                required DateTime pooledAt,
                Value<DateTime?> researchStartedAt = const Value.absent(),
                Value<DateTime?> decidedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IdeasCompanion.insert(
                id: id,
                ownerId: ownerId,
                title: title,
                pitch: pitch,
                importance: importance,
                status: status,
                revisitAt: revisitAt,
                projectId: projectId,
                createdAt: createdAt,
                pooledAt: pooledAt,
                researchStartedAt: researchStartedAt,
                decidedAt: decidedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Ideas, IdeaRow>(table),
                  BaseReferences<_$AppDatabase, Ideas, IdeaRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $IdeasProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Ideas,
      IdeaRow,
      $IdeasFilterComposer,
      $IdeasOrderingComposer,
      $IdeasAnnotationComposer,
      $IdeasCreateCompanionBuilder,
      $IdeasUpdateCompanionBuilder,
      (IdeaRow, BaseReferences<_$AppDatabase, Ideas, IdeaRow>),
      IdeaRow,
      PrefetchHooks Function()
    >;
typedef $DecisionsCreateCompanionBuilder = DecisionsCompanion Function({
  required String id,
  required String ownerId,
  Value<String?> ideaId,
  Value<String?> projectId,
  required String category,
  required String question,
  required String choice,
  required String rationale,
  Value<String> alternatives,
  Value<String> status,
  Value<String?> supersededBy,
  required DateTime decidedAt,
  Value<int> rowid,
});
typedef $DecisionsUpdateCompanionBuilder = DecisionsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String?> ideaId,
  Value<String?> projectId,
  Value<String> category,
  Value<String> question,
  Value<String> choice,
  Value<String> rationale,
  Value<String> alternatives,
  Value<String> status,
  Value<String?> supersededBy,
  Value<DateTime> decidedAt,
  Value<int> rowid,
});

class $DecisionsFilterComposer extends Composer<_$AppDatabase, Decisions> {
  $DecisionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ideaId => $composableBuilder(
    column: $table.ideaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get choice => $composableBuilder(
    column: $table.choice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rationale => $composableBuilder(
    column: $table.rationale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get alternatives => $composableBuilder(
    column: $table.alternatives,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get supersededBy => $composableBuilder(
    column: $table.supersededBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get decidedAt =>
      $composableBuilder(
        column: $table.decidedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $DecisionsOrderingComposer extends Composer<_$AppDatabase, Decisions> {
  $DecisionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ideaId => $composableBuilder(
    column: $table.ideaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get choice => $composableBuilder(
    column: $table.choice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rationale => $composableBuilder(
    column: $table.rationale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alternatives => $composableBuilder(
    column: $table.alternatives,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get supersededBy => $composableBuilder(
    column: $table.supersededBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get decidedAt => $composableBuilder(
    column: $table.decidedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $DecisionsAnnotationComposer extends Composer<_$AppDatabase, Decisions> {
  $DecisionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get ideaId =>
      $composableBuilder(column: $table.ideaId, builder: (column) => column);

  GeneratedColumn<String> get projectId =>
      $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get question =>
      $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<String> get choice =>
      $composableBuilder(column: $table.choice, builder: (column) => column);

  GeneratedColumn<String> get rationale =>
      $composableBuilder(column: $table.rationale, builder: (column) => column);

  GeneratedColumn<String> get alternatives => $composableBuilder(
    column: $table.alternatives,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get supersededBy => $composableBuilder(
    column: $table.supersededBy,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get decidedAt =>
      $composableBuilder(column: $table.decidedAt, builder: (column) => column);
}

class $DecisionsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Decisions,
          DecisionRow,
          $DecisionsFilterComposer,
          $DecisionsOrderingComposer,
          $DecisionsAnnotationComposer,
          $DecisionsCreateCompanionBuilder,
          $DecisionsUpdateCompanionBuilder,
          (DecisionRow, BaseReferences<_$AppDatabase, Decisions, DecisionRow>),
          DecisionRow,
          PrefetchHooks Function()
        > {
  $DecisionsTableManager(_$AppDatabase db, Decisions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $DecisionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $DecisionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $DecisionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String?> ideaId = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> question = const Value.absent(),
                Value<String> choice = const Value.absent(),
                Value<String> rationale = const Value.absent(),
                Value<String> alternatives = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> supersededBy = const Value.absent(),
                Value<DateTime> decidedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DecisionsCompanion(
                id: id,
                ownerId: ownerId,
                ideaId: ideaId,
                projectId: projectId,
                category: category,
                question: question,
                choice: choice,
                rationale: rationale,
                alternatives: alternatives,
                status: status,
                supersededBy: supersededBy,
                decidedAt: decidedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                Value<String?> ideaId = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                required String category,
                required String question,
                required String choice,
                required String rationale,
                Value<String> alternatives = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> supersededBy = const Value.absent(),
                required DateTime decidedAt,
                Value<int> rowid = const Value.absent(),
              }) => DecisionsCompanion.insert(
                id: id,
                ownerId: ownerId,
                ideaId: ideaId,
                projectId: projectId,
                category: category,
                question: question,
                choice: choice,
                rationale: rationale,
                alternatives: alternatives,
                status: status,
                supersededBy: supersededBy,
                decidedAt: decidedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Decisions, DecisionRow>(table),
                  BaseReferences<_$AppDatabase, Decisions, DecisionRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $DecisionsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Decisions,
      DecisionRow,
      $DecisionsFilterComposer,
      $DecisionsOrderingComposer,
      $DecisionsAnnotationComposer,
      $DecisionsCreateCompanionBuilder,
      $DecisionsUpdateCompanionBuilder,
      (DecisionRow, BaseReferences<_$AppDatabase, Decisions, DecisionRow>),
      DecisionRow,
      PrefetchHooks Function()
    >;
typedef $EventsCreateCompanionBuilder = EventsCompanion Function({
  Value<int> id,
  required String ownerId,
  Value<String?> ideaId,
  Value<String?> projectId,
  required String actor,
  required String type,
  Value<String> payload,
  required DateTime createdAt,
});
typedef $EventsUpdateCompanionBuilder = EventsCompanion Function({
  Value<int> id,
  Value<String> ownerId,
  Value<String?> ideaId,
  Value<String?> projectId,
  Value<String> actor,
  Value<String> type,
  Value<String> payload,
  Value<DateTime> createdAt,
});

class $EventsFilterComposer extends Composer<_$AppDatabase, Events> {
  $EventsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ideaId => $composableBuilder(
    column: $table.ideaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actor => $composableBuilder(
    column: $table.actor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $EventsOrderingComposer extends Composer<_$AppDatabase, Events> {
  $EventsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ideaId => $composableBuilder(
    column: $table.ideaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actor => $composableBuilder(
    column: $table.actor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $EventsAnnotationComposer extends Composer<_$AppDatabase, Events> {
  $EventsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get ideaId =>
      $composableBuilder(column: $table.ideaId, builder: (column) => column);

  GeneratedColumn<String> get projectId =>
      $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get actor =>
      $composableBuilder(column: $table.actor, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $EventsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Events,
          EventRow,
          $EventsFilterComposer,
          $EventsOrderingComposer,
          $EventsAnnotationComposer,
          $EventsCreateCompanionBuilder,
          $EventsUpdateCompanionBuilder,
          (EventRow, BaseReferences<_$AppDatabase, Events, EventRow>),
          EventRow,
          PrefetchHooks Function()
        > {
  $EventsTableManager(_$AppDatabase db, Events table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $EventsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $EventsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $EventsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String?> ideaId = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                Value<String> actor = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => EventsCompanion(
                id: id,
                ownerId: ownerId,
                ideaId: ideaId,
                projectId: projectId,
                actor: actor,
                type: type,
                payload: payload,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String ownerId,
                Value<String?> ideaId = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                required String actor,
                required String type,
                Value<String> payload = const Value.absent(),
                required DateTime createdAt,
              }) => EventsCompanion.insert(
                id: id,
                ownerId: ownerId,
                ideaId: ideaId,
                projectId: projectId,
                actor: actor,
                type: type,
                payload: payload,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Events, EventRow>(table),
                  BaseReferences<_$AppDatabase, Events, EventRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $EventsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Events,
      EventRow,
      $EventsFilterComposer,
      $EventsOrderingComposer,
      $EventsAnnotationComposer,
      $EventsCreateCompanionBuilder,
      $EventsUpdateCompanionBuilder,
      (EventRow, BaseReferences<_$AppDatabase, Events, EventRow>),
      EventRow,
      PrefetchHooks Function()
    >;
typedef $SuggestionsCreateCompanionBuilder = SuggestionsCompanion Function({
  required String id,
  required String ownerId,
  Value<String?> ideaId,
  Value<String?> projectId,
  required String kind,
  required String payload,
  Value<String> status,
  required String source,
  required DateTime createdAt,
  Value<DateTime?> resolvedAt,
  Value<int> rowid,
});
typedef $SuggestionsUpdateCompanionBuilder = SuggestionsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String?> ideaId,
  Value<String?> projectId,
  Value<String> kind,
  Value<String> payload,
  Value<String> status,
  Value<String> source,
  Value<DateTime> createdAt,
  Value<DateTime?> resolvedAt,
  Value<int> rowid,
});

class $SuggestionsFilterComposer extends Composer<_$AppDatabase, Suggestions> {
  $SuggestionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ideaId => $composableBuilder(
    column: $table.ideaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get resolvedAt =>
      $composableBuilder(
        column: $table.resolvedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $SuggestionsOrderingComposer
    extends Composer<_$AppDatabase, Suggestions> {
  $SuggestionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ideaId => $composableBuilder(
    column: $table.ideaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SuggestionsAnnotationComposer
    extends Composer<_$AppDatabase, Suggestions> {
  $SuggestionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get ideaId =>
      $composableBuilder(column: $table.ideaId, builder: (column) => column);

  GeneratedColumn<String> get projectId =>
      $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get resolvedAt =>
      $composableBuilder(
        column: $table.resolvedAt,
        builder: (column) => column,
      );
}

class $SuggestionsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Suggestions,
          SuggestionRow,
          $SuggestionsFilterComposer,
          $SuggestionsOrderingComposer,
          $SuggestionsAnnotationComposer,
          $SuggestionsCreateCompanionBuilder,
          $SuggestionsUpdateCompanionBuilder,
          (
            SuggestionRow,
            BaseReferences<_$AppDatabase, Suggestions, SuggestionRow>,
          ),
          SuggestionRow,
          PrefetchHooks Function()
        > {
  $SuggestionsTableManager(_$AppDatabase db, Suggestions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SuggestionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SuggestionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SuggestionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String?> ideaId = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SuggestionsCompanion(
                id: id,
                ownerId: ownerId,
                ideaId: ideaId,
                projectId: projectId,
                kind: kind,
                payload: payload,
                status: status,
                source: source,
                createdAt: createdAt,
                resolvedAt: resolvedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                Value<String?> ideaId = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                required String kind,
                required String payload,
                Value<String> status = const Value.absent(),
                required String source,
                required DateTime createdAt,
                Value<DateTime?> resolvedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SuggestionsCompanion.insert(
                id: id,
                ownerId: ownerId,
                ideaId: ideaId,
                projectId: projectId,
                kind: kind,
                payload: payload,
                status: status,
                source: source,
                createdAt: createdAt,
                resolvedAt: resolvedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Suggestions, SuggestionRow>(table),
                  BaseReferences<_$AppDatabase, Suggestions, SuggestionRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SuggestionsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Suggestions,
      SuggestionRow,
      $SuggestionsFilterComposer,
      $SuggestionsOrderingComposer,
      $SuggestionsAnnotationComposer,
      $SuggestionsCreateCompanionBuilder,
      $SuggestionsUpdateCompanionBuilder,
      (
        SuggestionRow,
        BaseReferences<_$AppDatabase, Suggestions, SuggestionRow>,
      ),
      SuggestionRow,
      PrefetchHooks Function()
    >;
typedef $IdeaEvidenceCreateCompanionBuilder = IdeaEvidenceCompanion Function({
  required String id,
  required String ownerId,
  required String ideaId,
  required String kind,
  required String polarity,
  required String strength,
  required String claim,
  required String sourceRef,
  required DateTime observedAt,
  Value<String?> briefSuggestionId,
  required String dedupeKey,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $IdeaEvidenceUpdateCompanionBuilder = IdeaEvidenceCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> ideaId,
  Value<String> kind,
  Value<String> polarity,
  Value<String> strength,
  Value<String> claim,
  Value<String> sourceRef,
  Value<DateTime> observedAt,
  Value<String?> briefSuggestionId,
  Value<String> dedupeKey,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $IdeaEvidenceFilterComposer
    extends Composer<_$AppDatabase, IdeaEvidence> {
  $IdeaEvidenceFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ideaId => $composableBuilder(
    column: $table.ideaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get polarity => $composableBuilder(
    column: $table.polarity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get strength => $composableBuilder(
    column: $table.strength,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get claim => $composableBuilder(
    column: $table.claim,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceRef => $composableBuilder(
    column: $table.sourceRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get observedAt =>
      $composableBuilder(
        column: $table.observedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get briefSuggestionId => $composableBuilder(
    column: $table.briefSuggestionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dedupeKey => $composableBuilder(
    column: $table.dedupeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $IdeaEvidenceOrderingComposer
    extends Composer<_$AppDatabase, IdeaEvidence> {
  $IdeaEvidenceOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ideaId => $composableBuilder(
    column: $table.ideaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get polarity => $composableBuilder(
    column: $table.polarity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get strength => $composableBuilder(
    column: $table.strength,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get claim => $composableBuilder(
    column: $table.claim,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceRef => $composableBuilder(
    column: $table.sourceRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get observedAt => $composableBuilder(
    column: $table.observedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get briefSuggestionId => $composableBuilder(
    column: $table.briefSuggestionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dedupeKey => $composableBuilder(
    column: $table.dedupeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $IdeaEvidenceAnnotationComposer
    extends Composer<_$AppDatabase, IdeaEvidence> {
  $IdeaEvidenceAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get ideaId =>
      $composableBuilder(column: $table.ideaId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get polarity =>
      $composableBuilder(column: $table.polarity, builder: (column) => column);

  GeneratedColumn<String> get strength =>
      $composableBuilder(column: $table.strength, builder: (column) => column);

  GeneratedColumn<String> get claim =>
      $composableBuilder(column: $table.claim, builder: (column) => column);

  GeneratedColumn<String> get sourceRef =>
      $composableBuilder(column: $table.sourceRef, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get observedAt =>
      $composableBuilder(
        column: $table.observedAt,
        builder: (column) => column,
      );

  GeneratedColumn<String> get briefSuggestionId => $composableBuilder(
    column: $table.briefSuggestionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dedupeKey =>
      $composableBuilder(column: $table.dedupeKey, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $IdeaEvidenceTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          IdeaEvidence,
          IdeaEvidenceRow,
          $IdeaEvidenceFilterComposer,
          $IdeaEvidenceOrderingComposer,
          $IdeaEvidenceAnnotationComposer,
          $IdeaEvidenceCreateCompanionBuilder,
          $IdeaEvidenceUpdateCompanionBuilder,
          (
            IdeaEvidenceRow,
            BaseReferences<_$AppDatabase, IdeaEvidence, IdeaEvidenceRow>,
          ),
          IdeaEvidenceRow,
          PrefetchHooks Function()
        > {
  $IdeaEvidenceTableManager(_$AppDatabase db, IdeaEvidence table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $IdeaEvidenceFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $IdeaEvidenceOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $IdeaEvidenceAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> ideaId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> polarity = const Value.absent(),
                Value<String> strength = const Value.absent(),
                Value<String> claim = const Value.absent(),
                Value<String> sourceRef = const Value.absent(),
                Value<DateTime> observedAt = const Value.absent(),
                Value<String?> briefSuggestionId = const Value.absent(),
                Value<String> dedupeKey = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IdeaEvidenceCompanion(
                id: id,
                ownerId: ownerId,
                ideaId: ideaId,
                kind: kind,
                polarity: polarity,
                strength: strength,
                claim: claim,
                sourceRef: sourceRef,
                observedAt: observedAt,
                briefSuggestionId: briefSuggestionId,
                dedupeKey: dedupeKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String ideaId,
                required String kind,
                required String polarity,
                required String strength,
                required String claim,
                required String sourceRef,
                required DateTime observedAt,
                Value<String?> briefSuggestionId = const Value.absent(),
                required String dedupeKey,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => IdeaEvidenceCompanion.insert(
                id: id,
                ownerId: ownerId,
                ideaId: ideaId,
                kind: kind,
                polarity: polarity,
                strength: strength,
                claim: claim,
                sourceRef: sourceRef,
                observedAt: observedAt,
                briefSuggestionId: briefSuggestionId,
                dedupeKey: dedupeKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<IdeaEvidence, IdeaEvidenceRow>(table),
                  BaseReferences<_$AppDatabase, IdeaEvidence, IdeaEvidenceRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $IdeaEvidenceProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      IdeaEvidence,
      IdeaEvidenceRow,
      $IdeaEvidenceFilterComposer,
      $IdeaEvidenceOrderingComposer,
      $IdeaEvidenceAnnotationComposer,
      $IdeaEvidenceCreateCompanionBuilder,
      $IdeaEvidenceUpdateCompanionBuilder,
      (
        IdeaEvidenceRow,
        BaseReferences<_$AppDatabase, IdeaEvidence, IdeaEvidenceRow>,
      ),
      IdeaEvidenceRow,
      PrefetchHooks Function()
    >;
typedef $HypothesesCreateCompanionBuilder = HypothesesCompanion Function({
  required String id,
  required String ownerId,
  required String ideaId,
  required String kind,
  required String statement,
  required DateTime createdAt,
});
typedef $HypothesesUpdateCompanionBuilder = HypothesesCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> ideaId,
  Value<String> kind,
  Value<String> statement,
  Value<DateTime> createdAt,
});

class $HypothesesFilterComposer extends Composer<_$AppDatabase, Hypotheses> {
  $HypothesesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ideaId => $composableBuilder(
    column: $table.ideaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statement => $composableBuilder(
    column: $table.statement,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $HypothesesOrderingComposer extends Composer<_$AppDatabase, Hypotheses> {
  $HypothesesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ideaId => $composableBuilder(
    column: $table.ideaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statement => $composableBuilder(
    column: $table.statement,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $HypothesesAnnotationComposer
    extends Composer<_$AppDatabase, Hypotheses> {
  $HypothesesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get ideaId =>
      $composableBuilder(column: $table.ideaId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get statement =>
      $composableBuilder(column: $table.statement, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $HypothesesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Hypotheses,
          HypothesisRow,
          $HypothesesFilterComposer,
          $HypothesesOrderingComposer,
          $HypothesesAnnotationComposer,
          $HypothesesCreateCompanionBuilder,
          $HypothesesUpdateCompanionBuilder,
          (
            HypothesisRow,
            BaseReferences<_$AppDatabase, Hypotheses, HypothesisRow>,
          ),
          HypothesisRow,
          PrefetchHooks Function()
        > {
  $HypothesesTableManager(_$AppDatabase db, Hypotheses table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $HypothesesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $HypothesesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $HypothesesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> ideaId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> statement = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => HypothesesCompanion(
                id: id,
                ownerId: ownerId,
                ideaId: ideaId,
                kind: kind,
                statement: statement,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String ideaId,
                required String kind,
                required String statement,
                required DateTime createdAt,
              }) => HypothesesCompanion.insert(
                id: id,
                ownerId: ownerId,
                ideaId: ideaId,
                kind: kind,
                statement: statement,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Hypotheses, HypothesisRow>(table),
                  BaseReferences<_$AppDatabase, Hypotheses, HypothesisRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $HypothesesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Hypotheses,
      HypothesisRow,
      $HypothesesFilterComposer,
      $HypothesesOrderingComposer,
      $HypothesesAnnotationComposer,
      $HypothesesCreateCompanionBuilder,
      $HypothesesUpdateCompanionBuilder,
      (HypothesisRow, BaseReferences<_$AppDatabase, Hypotheses, HypothesisRow>),
      HypothesisRow,
      PrefetchHooks Function()
    >;
typedef $ExperimentsCreateCompanionBuilder = ExperimentsCompanion Function({
  required String id,
  required String ownerId,
  required String hypothesisId,
  required String method,
  required String metric,
  required String unit,
  required String direction,
  required double successValue,
  required double stopValue,
  required DateTime deadline,
  Value<double?> resultValue,
  Value<String?> resultSource,
  Value<String?> resultRef,
  Value<DateTime?> resultRecordedAt,
  required DateTime createdAt,
});
typedef $ExperimentsUpdateCompanionBuilder = ExperimentsCompanion Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> hypothesisId,
  Value<String> method,
  Value<String> metric,
  Value<String> unit,
  Value<String> direction,
  Value<double> successValue,
  Value<double> stopValue,
  Value<DateTime> deadline,
  Value<double?> resultValue,
  Value<String?> resultSource,
  Value<String?> resultRef,
  Value<DateTime?> resultRecordedAt,
  Value<DateTime> createdAt,
});

class $ExperimentsFilterComposer extends Composer<_$AppDatabase, Experiments> {
  $ExperimentsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hypothesisId => $composableBuilder(
    column: $table.hypothesisId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metric => $composableBuilder(
    column: $table.metric,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get successValue => $composableBuilder(
    column: $table.successValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stopValue => $composableBuilder(
    column: $table.stopValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get deadline =>
      $composableBuilder(
        column: $table.deadline,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get resultValue => $composableBuilder(
    column: $table.resultValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultSource => $composableBuilder(
    column: $table.resultSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultRef => $composableBuilder(
    column: $table.resultRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int>
  get resultRecordedAt => $composableBuilder(
    column: $table.resultRecordedAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $ExperimentsOrderingComposer
    extends Composer<_$AppDatabase, Experiments> {
  $ExperimentsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hypothesisId => $composableBuilder(
    column: $table.hypothesisId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metric => $composableBuilder(
    column: $table.metric,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get successValue => $composableBuilder(
    column: $table.successValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stopValue => $composableBuilder(
    column: $table.stopValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get resultValue => $composableBuilder(
    column: $table.resultValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultSource => $composableBuilder(
    column: $table.resultSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultRef => $composableBuilder(
    column: $table.resultRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resultRecordedAt => $composableBuilder(
    column: $table.resultRecordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ExperimentsAnnotationComposer
    extends Composer<_$AppDatabase, Experiments> {
  $ExperimentsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get hypothesisId => $composableBuilder(
    column: $table.hypothesisId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get metric =>
      $composableBuilder(column: $table.metric, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<double> get successValue => $composableBuilder(
    column: $table.successValue,
    builder: (column) => column,
  );

  GeneratedColumn<double> get stopValue =>
      $composableBuilder(column: $table.stopValue, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get deadline =>
      $composableBuilder(column: $table.deadline, builder: (column) => column);

  GeneratedColumn<double> get resultValue => $composableBuilder(
    column: $table.resultValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resultSource => $composableBuilder(
    column: $table.resultSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resultRef =>
      $composableBuilder(column: $table.resultRef, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get resultRecordedAt =>
      $composableBuilder(
        column: $table.resultRecordedAt,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $ExperimentsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Experiments,
          ExperimentRow,
          $ExperimentsFilterComposer,
          $ExperimentsOrderingComposer,
          $ExperimentsAnnotationComposer,
          $ExperimentsCreateCompanionBuilder,
          $ExperimentsUpdateCompanionBuilder,
          (
            ExperimentRow,
            BaseReferences<_$AppDatabase, Experiments, ExperimentRow>,
          ),
          ExperimentRow,
          PrefetchHooks Function()
        > {
  $ExperimentsTableManager(_$AppDatabase db, Experiments table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ExperimentsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ExperimentsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ExperimentsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> hypothesisId = const Value.absent(),
                Value<String> method = const Value.absent(),
                Value<String> metric = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<double> successValue = const Value.absent(),
                Value<double> stopValue = const Value.absent(),
                Value<DateTime> deadline = const Value.absent(),
                Value<double?> resultValue = const Value.absent(),
                Value<String?> resultSource = const Value.absent(),
                Value<String?> resultRef = const Value.absent(),
                Value<DateTime?> resultRecordedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ExperimentsCompanion(
                id: id,
                ownerId: ownerId,
                hypothesisId: hypothesisId,
                method: method,
                metric: metric,
                unit: unit,
                direction: direction,
                successValue: successValue,
                stopValue: stopValue,
                deadline: deadline,
                resultValue: resultValue,
                resultSource: resultSource,
                resultRef: resultRef,
                resultRecordedAt: resultRecordedAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String hypothesisId,
                required String method,
                required String metric,
                required String unit,
                required String direction,
                required double successValue,
                required double stopValue,
                required DateTime deadline,
                Value<double?> resultValue = const Value.absent(),
                Value<String?> resultSource = const Value.absent(),
                Value<String?> resultRef = const Value.absent(),
                Value<DateTime?> resultRecordedAt = const Value.absent(),
                required DateTime createdAt,
              }) => ExperimentsCompanion.insert(
                id: id,
                ownerId: ownerId,
                hypothesisId: hypothesisId,
                method: method,
                metric: metric,
                unit: unit,
                direction: direction,
                successValue: successValue,
                stopValue: stopValue,
                deadline: deadline,
                resultValue: resultValue,
                resultSource: resultSource,
                resultRef: resultRef,
                resultRecordedAt: resultRecordedAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Experiments, ExperimentRow>(table),
                  BaseReferences<_$AppDatabase, Experiments, ExperimentRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ExperimentsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Experiments,
      ExperimentRow,
      $ExperimentsFilterComposer,
      $ExperimentsOrderingComposer,
      $ExperimentsAnnotationComposer,
      $ExperimentsCreateCompanionBuilder,
      $ExperimentsUpdateCompanionBuilder,
      (
        ExperimentRow,
        BaseReferences<_$AppDatabase, Experiments, ExperimentRow>,
      ),
      ExperimentRow,
      PrefetchHooks Function()
    >;
typedef $ExperimentDecisionsCreateCompanionBuilder =
    ExperimentDecisionsCompanion Function({
      required String id,
      required String ownerId,
      required String experimentId,
      required String decision,
      required String rationale,
      Value<String?> evidenceId,
      Value<String?> pivotHypothesisId,
      required DateTime decidedAt,
    });
typedef $ExperimentDecisionsUpdateCompanionBuilder =
    ExperimentDecisionsCompanion Function({
      Value<String> id,
      Value<String> ownerId,
      Value<String> experimentId,
      Value<String> decision,
      Value<String> rationale,
      Value<String?> evidenceId,
      Value<String?> pivotHypothesisId,
      Value<DateTime> decidedAt,
    });

class $ExperimentDecisionsFilterComposer
    extends Composer<_$AppDatabase, ExperimentDecisions> {
  $ExperimentDecisionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get experimentId => $composableBuilder(
    column: $table.experimentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get decision => $composableBuilder(
    column: $table.decision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rationale => $composableBuilder(
    column: $table.rationale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get evidenceId => $composableBuilder(
    column: $table.evidenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pivotHypothesisId => $composableBuilder(
    column: $table.pivotHypothesisId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get decidedAt =>
      $composableBuilder(
        column: $table.decidedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $ExperimentDecisionsOrderingComposer
    extends Composer<_$AppDatabase, ExperimentDecisions> {
  $ExperimentDecisionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get experimentId => $composableBuilder(
    column: $table.experimentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get decision => $composableBuilder(
    column: $table.decision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rationale => $composableBuilder(
    column: $table.rationale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get evidenceId => $composableBuilder(
    column: $table.evidenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pivotHypothesisId => $composableBuilder(
    column: $table.pivotHypothesisId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get decidedAt => $composableBuilder(
    column: $table.decidedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ExperimentDecisionsAnnotationComposer
    extends Composer<_$AppDatabase, ExperimentDecisions> {
  $ExperimentDecisionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get experimentId => $composableBuilder(
    column: $table.experimentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get decision =>
      $composableBuilder(column: $table.decision, builder: (column) => column);

  GeneratedColumn<String> get rationale =>
      $composableBuilder(column: $table.rationale, builder: (column) => column);

  GeneratedColumn<String> get evidenceId => $composableBuilder(
    column: $table.evidenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pivotHypothesisId => $composableBuilder(
    column: $table.pivotHypothesisId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get decidedAt =>
      $composableBuilder(column: $table.decidedAt, builder: (column) => column);
}

class $ExperimentDecisionsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ExperimentDecisions,
          ExperimentDecisionRow,
          $ExperimentDecisionsFilterComposer,
          $ExperimentDecisionsOrderingComposer,
          $ExperimentDecisionsAnnotationComposer,
          $ExperimentDecisionsCreateCompanionBuilder,
          $ExperimentDecisionsUpdateCompanionBuilder,
          (
            ExperimentDecisionRow,
            BaseReferences<
              _$AppDatabase,
              ExperimentDecisions,
              ExperimentDecisionRow
            >,
          ),
          ExperimentDecisionRow,
          PrefetchHooks Function()
        > {
  $ExperimentDecisionsTableManager(_$AppDatabase db, ExperimentDecisions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ExperimentDecisionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ExperimentDecisionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ExperimentDecisionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> experimentId = const Value.absent(),
                Value<String> decision = const Value.absent(),
                Value<String> rationale = const Value.absent(),
                Value<String?> evidenceId = const Value.absent(),
                Value<String?> pivotHypothesisId = const Value.absent(),
                Value<DateTime> decidedAt = const Value.absent(),
              }) => ExperimentDecisionsCompanion(
                id: id,
                ownerId: ownerId,
                experimentId: experimentId,
                decision: decision,
                rationale: rationale,
                evidenceId: evidenceId,
                pivotHypothesisId: pivotHypothesisId,
                decidedAt: decidedAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ownerId,
                required String experimentId,
                required String decision,
                required String rationale,
                Value<String?> evidenceId = const Value.absent(),
                Value<String?> pivotHypothesisId = const Value.absent(),
                required DateTime decidedAt,
              }) => ExperimentDecisionsCompanion.insert(
                id: id,
                ownerId: ownerId,
                experimentId: experimentId,
                decision: decision,
                rationale: rationale,
                evidenceId: evidenceId,
                pivotHypothesisId: pivotHypothesisId,
                decidedAt: decidedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ExperimentDecisions, ExperimentDecisionRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    ExperimentDecisions,
                    ExperimentDecisionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ExperimentDecisionsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ExperimentDecisions,
      ExperimentDecisionRow,
      $ExperimentDecisionsFilterComposer,
      $ExperimentDecisionsOrderingComposer,
      $ExperimentDecisionsAnnotationComposer,
      $ExperimentDecisionsCreateCompanionBuilder,
      $ExperimentDecisionsUpdateCompanionBuilder,
      (
        ExperimentDecisionRow,
        BaseReferences<
          _$AppDatabase,
          ExperimentDecisions,
          ExperimentDecisionRow
        >,
      ),
      ExperimentDecisionRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $UsersTableManager get users => $UsersTableManager(_db, _db.users);
  $IdeasTableManager get ideas => $IdeasTableManager(_db, _db.ideas);
  $DecisionsTableManager get decisions =>
      $DecisionsTableManager(_db, _db.decisions);
  $EventsTableManager get events => $EventsTableManager(_db, _db.events);
  $SuggestionsTableManager get suggestions =>
      $SuggestionsTableManager(_db, _db.suggestions);
  $IdeaEvidenceTableManager get ideaEvidence =>
      $IdeaEvidenceTableManager(_db, _db.ideaEvidence);
  $HypothesesTableManager get hypotheses =>
      $HypothesesTableManager(_db, _db.hypotheses);
  $ExperimentsTableManager get experiments =>
      $ExperimentsTableManager(_db, _db.experiments);
  $ExperimentDecisionsTableManager get experimentDecisions =>
      $ExperimentDecisionsTableManager(_db, _db.experimentDecisions);
}
