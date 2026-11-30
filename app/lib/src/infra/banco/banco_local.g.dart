// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'banco_local.dart';

// ignore_for_file: type=lint
class $ConferenciasTable extends Conferencias
    with TableInfo<$ConferenciasTable, LinhaDeConferencia> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConferenciasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codigoDaSalaMeta = const VerificationMeta(
    'codigoDaSala',
  );
  @override
  late final GeneratedColumn<String> codigoDaSala = GeneratedColumn<String>(
    'codigo_da_sala',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeDaSalaMeta = const VerificationMeta(
    'nomeDaSala',
  );
  @override
  late final GeneratedColumn<String> nomeDaSala = GeneratedColumn<String>(
    'nome_da_sala',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operadorMeta = const VerificationMeta(
    'operador',
  );
  @override
  late final GeneratedColumn<String> operador = GeneratedColumn<String>(
    'operador',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inicioMeta = const VerificationMeta('inicio');
  @override
  late final GeneratedColumn<DateTime> inicio = GeneratedColumn<DateTime>(
    'inicio',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fimMeta = const VerificationMeta('fim');
  @override
  late final GeneratedColumn<DateTime> fim = GeneratedColumn<DateTime>(
    'fim',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Set<String>, String> esperados =
      GeneratedColumn<String>(
        'esperados',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Set<String>>($ConferenciasTable.$converteresperados);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    codigoDaSala,
    nomeDaSala,
    operador,
    inicio,
    fim,
    esperados,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conferencias';
  @override
  VerificationContext validateIntegrity(
    Insertable<LinhaDeConferencia> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('codigo_da_sala')) {
      context.handle(
        _codigoDaSalaMeta,
        codigoDaSala.isAcceptableOrUnknown(
          data['codigo_da_sala']!,
          _codigoDaSalaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_codigoDaSalaMeta);
    }
    if (data.containsKey('nome_da_sala')) {
      context.handle(
        _nomeDaSalaMeta,
        nomeDaSala.isAcceptableOrUnknown(
          data['nome_da_sala']!,
          _nomeDaSalaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nomeDaSalaMeta);
    }
    if (data.containsKey('operador')) {
      context.handle(
        _operadorMeta,
        operador.isAcceptableOrUnknown(data['operador']!, _operadorMeta),
      );
    }
    if (data.containsKey('inicio')) {
      context.handle(
        _inicioMeta,
        inicio.isAcceptableOrUnknown(data['inicio']!, _inicioMeta),
      );
    } else if (isInserting) {
      context.missing(_inicioMeta);
    }
    if (data.containsKey('fim')) {
      context.handle(
        _fimMeta,
        fim.isAcceptableOrUnknown(data['fim']!, _fimMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LinhaDeConferencia map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LinhaDeConferencia(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      codigoDaSala: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codigo_da_sala'],
      )!,
      nomeDaSala: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome_da_sala'],
      )!,
      operador: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operador'],
      ),
      inicio: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}inicio'],
      )!,
      fim: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fim'],
      ),
      esperados: $ConferenciasTable.$converteresperados.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}esperados'],
        )!,
      ),
    );
  }

  @override
  $ConferenciasTable createAlias(String alias) {
    return $ConferenciasTable(attachedDatabase, alias);
  }

  static TypeConverter<Set<String>, String> $converteresperados =
      const ConversorDeCodigos();
}

class LinhaDeConferencia extends DataClass
    implements Insertable<LinhaDeConferencia> {
  final String id;
  final String codigoDaSala;
  final String nomeDaSala;
  final String? operador;
  final DateTime inicio;

  /// `null` = em andamento. O estado não tem coluna própria: assim, o banco
  /// não guarda um estado diferente da data de fim.
  final DateTime? fim;
  final Set<String> esperados;
  const LinhaDeConferencia({
    required this.id,
    required this.codigoDaSala,
    required this.nomeDaSala,
    this.operador,
    required this.inicio,
    this.fim,
    required this.esperados,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['codigo_da_sala'] = Variable<String>(codigoDaSala);
    map['nome_da_sala'] = Variable<String>(nomeDaSala);
    if (!nullToAbsent || operador != null) {
      map['operador'] = Variable<String>(operador);
    }
    map['inicio'] = Variable<DateTime>(inicio);
    if (!nullToAbsent || fim != null) {
      map['fim'] = Variable<DateTime>(fim);
    }
    {
      map['esperados'] = Variable<String>(
        $ConferenciasTable.$converteresperados.toSql(esperados),
      );
    }
    return map;
  }

  ConferenciasCompanion toCompanion(bool nullToAbsent) {
    return ConferenciasCompanion(
      id: Value(id),
      codigoDaSala: Value(codigoDaSala),
      nomeDaSala: Value(nomeDaSala),
      operador: operador == null && nullToAbsent
          ? const Value.absent()
          : Value(operador),
      inicio: Value(inicio),
      fim: fim == null && nullToAbsent ? const Value.absent() : Value(fim),
      esperados: Value(esperados),
    );
  }

  factory LinhaDeConferencia.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LinhaDeConferencia(
      id: serializer.fromJson<String>(json['id']),
      codigoDaSala: serializer.fromJson<String>(json['codigoDaSala']),
      nomeDaSala: serializer.fromJson<String>(json['nomeDaSala']),
      operador: serializer.fromJson<String?>(json['operador']),
      inicio: serializer.fromJson<DateTime>(json['inicio']),
      fim: serializer.fromJson<DateTime?>(json['fim']),
      esperados: serializer.fromJson<Set<String>>(json['esperados']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'codigoDaSala': serializer.toJson<String>(codigoDaSala),
      'nomeDaSala': serializer.toJson<String>(nomeDaSala),
      'operador': serializer.toJson<String?>(operador),
      'inicio': serializer.toJson<DateTime>(inicio),
      'fim': serializer.toJson<DateTime?>(fim),
      'esperados': serializer.toJson<Set<String>>(esperados),
    };
  }

  LinhaDeConferencia copyWith({
    String? id,
    String? codigoDaSala,
    String? nomeDaSala,
    Value<String?> operador = const Value.absent(),
    DateTime? inicio,
    Value<DateTime?> fim = const Value.absent(),
    Set<String>? esperados,
  }) => LinhaDeConferencia(
    id: id ?? this.id,
    codigoDaSala: codigoDaSala ?? this.codigoDaSala,
    nomeDaSala: nomeDaSala ?? this.nomeDaSala,
    operador: operador.present ? operador.value : this.operador,
    inicio: inicio ?? this.inicio,
    fim: fim.present ? fim.value : this.fim,
    esperados: esperados ?? this.esperados,
  );
  LinhaDeConferencia copyWithCompanion(ConferenciasCompanion data) {
    return LinhaDeConferencia(
      id: data.id.present ? data.id.value : this.id,
      codigoDaSala: data.codigoDaSala.present
          ? data.codigoDaSala.value
          : this.codigoDaSala,
      nomeDaSala: data.nomeDaSala.present
          ? data.nomeDaSala.value
          : this.nomeDaSala,
      operador: data.operador.present ? data.operador.value : this.operador,
      inicio: data.inicio.present ? data.inicio.value : this.inicio,
      fim: data.fim.present ? data.fim.value : this.fim,
      esperados: data.esperados.present ? data.esperados.value : this.esperados,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LinhaDeConferencia(')
          ..write('id: $id, ')
          ..write('codigoDaSala: $codigoDaSala, ')
          ..write('nomeDaSala: $nomeDaSala, ')
          ..write('operador: $operador, ')
          ..write('inicio: $inicio, ')
          ..write('fim: $fim, ')
          ..write('esperados: $esperados')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    codigoDaSala,
    nomeDaSala,
    operador,
    inicio,
    fim,
    esperados,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LinhaDeConferencia &&
          other.id == this.id &&
          other.codigoDaSala == this.codigoDaSala &&
          other.nomeDaSala == this.nomeDaSala &&
          other.operador == this.operador &&
          other.inicio == this.inicio &&
          other.fim == this.fim &&
          other.esperados == this.esperados);
}

class ConferenciasCompanion extends UpdateCompanion<LinhaDeConferencia> {
  final Value<String> id;
  final Value<String> codigoDaSala;
  final Value<String> nomeDaSala;
  final Value<String?> operador;
  final Value<DateTime> inicio;
  final Value<DateTime?> fim;
  final Value<Set<String>> esperados;
  final Value<int> rowid;
  const ConferenciasCompanion({
    this.id = const Value.absent(),
    this.codigoDaSala = const Value.absent(),
    this.nomeDaSala = const Value.absent(),
    this.operador = const Value.absent(),
    this.inicio = const Value.absent(),
    this.fim = const Value.absent(),
    this.esperados = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConferenciasCompanion.insert({
    required String id,
    required String codigoDaSala,
    required String nomeDaSala,
    this.operador = const Value.absent(),
    required DateTime inicio,
    this.fim = const Value.absent(),
    required Set<String> esperados,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       codigoDaSala = Value(codigoDaSala),
       nomeDaSala = Value(nomeDaSala),
       inicio = Value(inicio),
       esperados = Value(esperados);
  static Insertable<LinhaDeConferencia> custom({
    Expression<String>? id,
    Expression<String>? codigoDaSala,
    Expression<String>? nomeDaSala,
    Expression<String>? operador,
    Expression<DateTime>? inicio,
    Expression<DateTime>? fim,
    Expression<String>? esperados,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (codigoDaSala != null) 'codigo_da_sala': codigoDaSala,
      if (nomeDaSala != null) 'nome_da_sala': nomeDaSala,
      if (operador != null) 'operador': operador,
      if (inicio != null) 'inicio': inicio,
      if (fim != null) 'fim': fim,
      if (esperados != null) 'esperados': esperados,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConferenciasCompanion copyWith({
    Value<String>? id,
    Value<String>? codigoDaSala,
    Value<String>? nomeDaSala,
    Value<String?>? operador,
    Value<DateTime>? inicio,
    Value<DateTime?>? fim,
    Value<Set<String>>? esperados,
    Value<int>? rowid,
  }) {
    return ConferenciasCompanion(
      id: id ?? this.id,
      codigoDaSala: codigoDaSala ?? this.codigoDaSala,
      nomeDaSala: nomeDaSala ?? this.nomeDaSala,
      operador: operador ?? this.operador,
      inicio: inicio ?? this.inicio,
      fim: fim ?? this.fim,
      esperados: esperados ?? this.esperados,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (codigoDaSala.present) {
      map['codigo_da_sala'] = Variable<String>(codigoDaSala.value);
    }
    if (nomeDaSala.present) {
      map['nome_da_sala'] = Variable<String>(nomeDaSala.value);
    }
    if (operador.present) {
      map['operador'] = Variable<String>(operador.value);
    }
    if (inicio.present) {
      map['inicio'] = Variable<DateTime>(inicio.value);
    }
    if (fim.present) {
      map['fim'] = Variable<DateTime>(fim.value);
    }
    if (esperados.present) {
      map['esperados'] = Variable<String>(
        $ConferenciasTable.$converteresperados.toSql(esperados.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConferenciasCompanion(')
          ..write('id: $id, ')
          ..write('codigoDaSala: $codigoDaSala, ')
          ..write('nomeDaSala: $nomeDaSala, ')
          ..write('operador: $operador, ')
          ..write('inicio: $inicio, ')
          ..write('fim: $fim, ')
          ..write('esperados: $esperados, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LeiturasTable extends Leituras
    with TableInfo<$LeiturasTable, LinhaDeLeitura> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LeiturasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _conferenciaIdMeta = const VerificationMeta(
    'conferenciaId',
  );
  @override
  late final GeneratedColumn<String> conferenciaId = GeneratedColumn<String>(
    'conferencia_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES conferencias (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _codigoMeta = const VerificationMeta('codigo');
  @override
  late final GeneratedColumn<String> codigo = GeneratedColumn<String>(
    'codigo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<OrigemDaTag, String> origem =
      GeneratedColumn<String>(
        'origem',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<OrigemDaTag>($LeiturasTable.$converterorigem);
  static const VerificationMeta _primeiraLeituraMeta = const VerificationMeta(
    'primeiraLeitura',
  );
  @override
  late final GeneratedColumn<DateTime> primeiraLeitura =
      GeneratedColumn<DateTime>(
        'primeira_leitura',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _rssiMeta = const VerificationMeta('rssi');
  @override
  late final GeneratedColumn<int> rssi = GeneratedColumn<int>(
    'rssi',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vezesMeta = const VerificationMeta('vezes');
  @override
  late final GeneratedColumn<int> vezes = GeneratedColumn<int>(
    'vezes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ordemMeta = const VerificationMeta('ordem');
  @override
  late final GeneratedColumn<int> ordem = GeneratedColumn<int>(
    'ordem',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    conferenciaId,
    codigo,
    origem,
    primeiraLeitura,
    rssi,
    vezes,
    ordem,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'leituras';
  @override
  VerificationContext validateIntegrity(
    Insertable<LinhaDeLeitura> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('conferencia_id')) {
      context.handle(
        _conferenciaIdMeta,
        conferenciaId.isAcceptableOrUnknown(
          data['conferencia_id']!,
          _conferenciaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conferenciaIdMeta);
    }
    if (data.containsKey('codigo')) {
      context.handle(
        _codigoMeta,
        codigo.isAcceptableOrUnknown(data['codigo']!, _codigoMeta),
      );
    } else if (isInserting) {
      context.missing(_codigoMeta);
    }
    if (data.containsKey('primeira_leitura')) {
      context.handle(
        _primeiraLeituraMeta,
        primeiraLeitura.isAcceptableOrUnknown(
          data['primeira_leitura']!,
          _primeiraLeituraMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_primeiraLeituraMeta);
    }
    if (data.containsKey('rssi')) {
      context.handle(
        _rssiMeta,
        rssi.isAcceptableOrUnknown(data['rssi']!, _rssiMeta),
      );
    }
    if (data.containsKey('vezes')) {
      context.handle(
        _vezesMeta,
        vezes.isAcceptableOrUnknown(data['vezes']!, _vezesMeta),
      );
    } else if (isInserting) {
      context.missing(_vezesMeta);
    }
    if (data.containsKey('ordem')) {
      context.handle(
        _ordemMeta,
        ordem.isAcceptableOrUnknown(data['ordem']!, _ordemMeta),
      );
    } else if (isInserting) {
      context.missing(_ordemMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {conferenciaId, codigo};
  @override
  LinhaDeLeitura map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LinhaDeLeitura(
      conferenciaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conferencia_id'],
      )!,
      codigo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codigo'],
      )!,
      origem: $LeiturasTable.$converterorigem.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}origem'],
        )!,
      ),
      primeiraLeitura: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}primeira_leitura'],
      )!,
      rssi: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rssi'],
      ),
      vezes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vezes'],
      )!,
      ordem: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordem'],
      )!,
    );
  }

  @override
  $LeiturasTable createAlias(String alias) {
    return $LeiturasTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<OrigemDaTag, String, String> $converterorigem =
      const EnumNameConverter<OrigemDaTag>(OrigemDaTag.values);
}

class LinhaDeLeitura extends DataClass implements Insertable<LinhaDeLeitura> {
  final String conferenciaId;
  final String codigo;
  final OrigemDaTag origem;
  final DateTime primeiraLeitura;
  final int? rssi;
  final int vezes;

  /// Posição na ordem da leitura. Várias leituras de um lote têm a mesma
  /// hora, então a hora sozinha não ordena.
  final int ordem;
  const LinhaDeLeitura({
    required this.conferenciaId,
    required this.codigo,
    required this.origem,
    required this.primeiraLeitura,
    this.rssi,
    required this.vezes,
    required this.ordem,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['conferencia_id'] = Variable<String>(conferenciaId);
    map['codigo'] = Variable<String>(codigo);
    {
      map['origem'] = Variable<String>(
        $LeiturasTable.$converterorigem.toSql(origem),
      );
    }
    map['primeira_leitura'] = Variable<DateTime>(primeiraLeitura);
    if (!nullToAbsent || rssi != null) {
      map['rssi'] = Variable<int>(rssi);
    }
    map['vezes'] = Variable<int>(vezes);
    map['ordem'] = Variable<int>(ordem);
    return map;
  }

  LeiturasCompanion toCompanion(bool nullToAbsent) {
    return LeiturasCompanion(
      conferenciaId: Value(conferenciaId),
      codigo: Value(codigo),
      origem: Value(origem),
      primeiraLeitura: Value(primeiraLeitura),
      rssi: rssi == null && nullToAbsent ? const Value.absent() : Value(rssi),
      vezes: Value(vezes),
      ordem: Value(ordem),
    );
  }

  factory LinhaDeLeitura.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LinhaDeLeitura(
      conferenciaId: serializer.fromJson<String>(json['conferenciaId']),
      codigo: serializer.fromJson<String>(json['codigo']),
      origem: $LeiturasTable.$converterorigem.fromJson(
        serializer.fromJson<String>(json['origem']),
      ),
      primeiraLeitura: serializer.fromJson<DateTime>(json['primeiraLeitura']),
      rssi: serializer.fromJson<int?>(json['rssi']),
      vezes: serializer.fromJson<int>(json['vezes']),
      ordem: serializer.fromJson<int>(json['ordem']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'conferenciaId': serializer.toJson<String>(conferenciaId),
      'codigo': serializer.toJson<String>(codigo),
      'origem': serializer.toJson<String>(
        $LeiturasTable.$converterorigem.toJson(origem),
      ),
      'primeiraLeitura': serializer.toJson<DateTime>(primeiraLeitura),
      'rssi': serializer.toJson<int?>(rssi),
      'vezes': serializer.toJson<int>(vezes),
      'ordem': serializer.toJson<int>(ordem),
    };
  }

  LinhaDeLeitura copyWith({
    String? conferenciaId,
    String? codigo,
    OrigemDaTag? origem,
    DateTime? primeiraLeitura,
    Value<int?> rssi = const Value.absent(),
    int? vezes,
    int? ordem,
  }) => LinhaDeLeitura(
    conferenciaId: conferenciaId ?? this.conferenciaId,
    codigo: codigo ?? this.codigo,
    origem: origem ?? this.origem,
    primeiraLeitura: primeiraLeitura ?? this.primeiraLeitura,
    rssi: rssi.present ? rssi.value : this.rssi,
    vezes: vezes ?? this.vezes,
    ordem: ordem ?? this.ordem,
  );
  LinhaDeLeitura copyWithCompanion(LeiturasCompanion data) {
    return LinhaDeLeitura(
      conferenciaId: data.conferenciaId.present
          ? data.conferenciaId.value
          : this.conferenciaId,
      codigo: data.codigo.present ? data.codigo.value : this.codigo,
      origem: data.origem.present ? data.origem.value : this.origem,
      primeiraLeitura: data.primeiraLeitura.present
          ? data.primeiraLeitura.value
          : this.primeiraLeitura,
      rssi: data.rssi.present ? data.rssi.value : this.rssi,
      vezes: data.vezes.present ? data.vezes.value : this.vezes,
      ordem: data.ordem.present ? data.ordem.value : this.ordem,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LinhaDeLeitura(')
          ..write('conferenciaId: $conferenciaId, ')
          ..write('codigo: $codigo, ')
          ..write('origem: $origem, ')
          ..write('primeiraLeitura: $primeiraLeitura, ')
          ..write('rssi: $rssi, ')
          ..write('vezes: $vezes, ')
          ..write('ordem: $ordem')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    conferenciaId,
    codigo,
    origem,
    primeiraLeitura,
    rssi,
    vezes,
    ordem,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LinhaDeLeitura &&
          other.conferenciaId == this.conferenciaId &&
          other.codigo == this.codigo &&
          other.origem == this.origem &&
          other.primeiraLeitura == this.primeiraLeitura &&
          other.rssi == this.rssi &&
          other.vezes == this.vezes &&
          other.ordem == this.ordem);
}

class LeiturasCompanion extends UpdateCompanion<LinhaDeLeitura> {
  final Value<String> conferenciaId;
  final Value<String> codigo;
  final Value<OrigemDaTag> origem;
  final Value<DateTime> primeiraLeitura;
  final Value<int?> rssi;
  final Value<int> vezes;
  final Value<int> ordem;
  final Value<int> rowid;
  const LeiturasCompanion({
    this.conferenciaId = const Value.absent(),
    this.codigo = const Value.absent(),
    this.origem = const Value.absent(),
    this.primeiraLeitura = const Value.absent(),
    this.rssi = const Value.absent(),
    this.vezes = const Value.absent(),
    this.ordem = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LeiturasCompanion.insert({
    required String conferenciaId,
    required String codigo,
    required OrigemDaTag origem,
    required DateTime primeiraLeitura,
    this.rssi = const Value.absent(),
    required int vezes,
    required int ordem,
    this.rowid = const Value.absent(),
  }) : conferenciaId = Value(conferenciaId),
       codigo = Value(codigo),
       origem = Value(origem),
       primeiraLeitura = Value(primeiraLeitura),
       vezes = Value(vezes),
       ordem = Value(ordem);
  static Insertable<LinhaDeLeitura> custom({
    Expression<String>? conferenciaId,
    Expression<String>? codigo,
    Expression<String>? origem,
    Expression<DateTime>? primeiraLeitura,
    Expression<int>? rssi,
    Expression<int>? vezes,
    Expression<int>? ordem,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (conferenciaId != null) 'conferencia_id': conferenciaId,
      if (codigo != null) 'codigo': codigo,
      if (origem != null) 'origem': origem,
      if (primeiraLeitura != null) 'primeira_leitura': primeiraLeitura,
      if (rssi != null) 'rssi': rssi,
      if (vezes != null) 'vezes': vezes,
      if (ordem != null) 'ordem': ordem,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LeiturasCompanion copyWith({
    Value<String>? conferenciaId,
    Value<String>? codigo,
    Value<OrigemDaTag>? origem,
    Value<DateTime>? primeiraLeitura,
    Value<int?>? rssi,
    Value<int>? vezes,
    Value<int>? ordem,
    Value<int>? rowid,
  }) {
    return LeiturasCompanion(
      conferenciaId: conferenciaId ?? this.conferenciaId,
      codigo: codigo ?? this.codigo,
      origem: origem ?? this.origem,
      primeiraLeitura: primeiraLeitura ?? this.primeiraLeitura,
      rssi: rssi ?? this.rssi,
      vezes: vezes ?? this.vezes,
      ordem: ordem ?? this.ordem,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (conferenciaId.present) {
      map['conferencia_id'] = Variable<String>(conferenciaId.value);
    }
    if (codigo.present) {
      map['codigo'] = Variable<String>(codigo.value);
    }
    if (origem.present) {
      map['origem'] = Variable<String>(
        $LeiturasTable.$converterorigem.toSql(origem.value),
      );
    }
    if (primeiraLeitura.present) {
      map['primeira_leitura'] = Variable<DateTime>(primeiraLeitura.value);
    }
    if (rssi.present) {
      map['rssi'] = Variable<int>(rssi.value);
    }
    if (vezes.present) {
      map['vezes'] = Variable<int>(vezes.value);
    }
    if (ordem.present) {
      map['ordem'] = Variable<int>(ordem.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LeiturasCompanion(')
          ..write('conferenciaId: $conferenciaId, ')
          ..write('codigo: $codigo, ')
          ..write('origem: $origem, ')
          ..write('primeiraLeitura: $primeiraLeitura, ')
          ..write('rssi: $rssi, ')
          ..write('vezes: $vezes, ')
          ..write('ordem: $ordem, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FilaDeEnvioTable extends FilaDeEnvio
    with TableInfo<$FilaDeEnvioTable, LinhaDaFila> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FilaDeEnvioTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _conferenciaIdMeta = const VerificationMeta(
    'conferenciaId',
  );
  @override
  late final GeneratedColumn<String> conferenciaId = GeneratedColumn<String>(
    'conferencia_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES conferencias (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _chaveDeIdempotenciaMeta =
      const VerificationMeta('chaveDeIdempotencia');
  @override
  late final GeneratedColumn<String> chaveDeIdempotencia =
      GeneratedColumn<String>(
        'chave_de_idempotencia',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
      );
  @override
  late final GeneratedColumnWithTypeConverter<EstadoDoEnvio, String> estado =
      GeneratedColumn<String>(
        'estado',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EstadoDoEnvio>($FilaDeEnvioTable.$converterestado);
  static const VerificationMeta _tentativasMeta = const VerificationMeta(
    'tentativas',
  );
  @override
  late final GeneratedColumn<int> tentativas = GeneratedColumn<int>(
    'tentativas',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _proximaTentativaEmMeta =
      const VerificationMeta('proximaTentativaEm');
  @override
  late final GeneratedColumn<DateTime> proximaTentativaEm =
      GeneratedColumn<DateTime>(
        'proxima_tentativa_em',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _criadoEmMeta = const VerificationMeta(
    'criadoEm',
  );
  @override
  late final GeneratedColumn<DateTime> criadoEm = GeneratedColumn<DateTime>(
    'criado_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ultimoErroMeta = const VerificationMeta(
    'ultimoErro',
  );
  @override
  late final GeneratedColumn<String> ultimoErro = GeneratedColumn<String>(
    'ultimo_erro',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    conferenciaId,
    chaveDeIdempotencia,
    estado,
    tentativas,
    proximaTentativaEm,
    criadoEm,
    ultimoErro,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fila_de_envio';
  @override
  VerificationContext validateIntegrity(
    Insertable<LinhaDaFila> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('conferencia_id')) {
      context.handle(
        _conferenciaIdMeta,
        conferenciaId.isAcceptableOrUnknown(
          data['conferencia_id']!,
          _conferenciaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conferenciaIdMeta);
    }
    if (data.containsKey('chave_de_idempotencia')) {
      context.handle(
        _chaveDeIdempotenciaMeta,
        chaveDeIdempotencia.isAcceptableOrUnknown(
          data['chave_de_idempotencia']!,
          _chaveDeIdempotenciaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chaveDeIdempotenciaMeta);
    }
    if (data.containsKey('tentativas')) {
      context.handle(
        _tentativasMeta,
        tentativas.isAcceptableOrUnknown(data['tentativas']!, _tentativasMeta),
      );
    } else if (isInserting) {
      context.missing(_tentativasMeta);
    }
    if (data.containsKey('proxima_tentativa_em')) {
      context.handle(
        _proximaTentativaEmMeta,
        proximaTentativaEm.isAcceptableOrUnknown(
          data['proxima_tentativa_em']!,
          _proximaTentativaEmMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_proximaTentativaEmMeta);
    }
    if (data.containsKey('criado_em')) {
      context.handle(
        _criadoEmMeta,
        criadoEm.isAcceptableOrUnknown(data['criado_em']!, _criadoEmMeta),
      );
    } else if (isInserting) {
      context.missing(_criadoEmMeta);
    }
    if (data.containsKey('ultimo_erro')) {
      context.handle(
        _ultimoErroMeta,
        ultimoErro.isAcceptableOrUnknown(data['ultimo_erro']!, _ultimoErroMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {conferenciaId};
  @override
  LinhaDaFila map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LinhaDaFila(
      conferenciaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conferencia_id'],
      )!,
      chaveDeIdempotencia: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chave_de_idempotencia'],
      )!,
      estado: $FilaDeEnvioTable.$converterestado.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}estado'],
        )!,
      ),
      tentativas: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tentativas'],
      )!,
      proximaTentativaEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}proxima_tentativa_em'],
      )!,
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      ultimoErro: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ultimo_erro'],
      ),
    );
  }

  @override
  $FilaDeEnvioTable createAlias(String alias) {
    return $FilaDeEnvioTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EstadoDoEnvio, String, String> $converterestado =
      const EnumNameConverter<EstadoDoEnvio>(EstadoDoEnvio.values);
}

class LinhaDaFila extends DataClass implements Insertable<LinhaDaFila> {
  final String conferenciaId;
  final String chaveDeIdempotencia;
  final EstadoDoEnvio estado;
  final int tentativas;
  final DateTime proximaTentativaEm;
  final DateTime criadoEm;
  final String? ultimoErro;
  const LinhaDaFila({
    required this.conferenciaId,
    required this.chaveDeIdempotencia,
    required this.estado,
    required this.tentativas,
    required this.proximaTentativaEm,
    required this.criadoEm,
    this.ultimoErro,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['conferencia_id'] = Variable<String>(conferenciaId);
    map['chave_de_idempotencia'] = Variable<String>(chaveDeIdempotencia);
    {
      map['estado'] = Variable<String>(
        $FilaDeEnvioTable.$converterestado.toSql(estado),
      );
    }
    map['tentativas'] = Variable<int>(tentativas);
    map['proxima_tentativa_em'] = Variable<DateTime>(proximaTentativaEm);
    map['criado_em'] = Variable<DateTime>(criadoEm);
    if (!nullToAbsent || ultimoErro != null) {
      map['ultimo_erro'] = Variable<String>(ultimoErro);
    }
    return map;
  }

  FilaDeEnvioCompanion toCompanion(bool nullToAbsent) {
    return FilaDeEnvioCompanion(
      conferenciaId: Value(conferenciaId),
      chaveDeIdempotencia: Value(chaveDeIdempotencia),
      estado: Value(estado),
      tentativas: Value(tentativas),
      proximaTentativaEm: Value(proximaTentativaEm),
      criadoEm: Value(criadoEm),
      ultimoErro: ultimoErro == null && nullToAbsent
          ? const Value.absent()
          : Value(ultimoErro),
    );
  }

  factory LinhaDaFila.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LinhaDaFila(
      conferenciaId: serializer.fromJson<String>(json['conferenciaId']),
      chaveDeIdempotencia: serializer.fromJson<String>(
        json['chaveDeIdempotencia'],
      ),
      estado: $FilaDeEnvioTable.$converterestado.fromJson(
        serializer.fromJson<String>(json['estado']),
      ),
      tentativas: serializer.fromJson<int>(json['tentativas']),
      proximaTentativaEm: serializer.fromJson<DateTime>(
        json['proximaTentativaEm'],
      ),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      ultimoErro: serializer.fromJson<String?>(json['ultimoErro']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'conferenciaId': serializer.toJson<String>(conferenciaId),
      'chaveDeIdempotencia': serializer.toJson<String>(chaveDeIdempotencia),
      'estado': serializer.toJson<String>(
        $FilaDeEnvioTable.$converterestado.toJson(estado),
      ),
      'tentativas': serializer.toJson<int>(tentativas),
      'proximaTentativaEm': serializer.toJson<DateTime>(proximaTentativaEm),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'ultimoErro': serializer.toJson<String?>(ultimoErro),
    };
  }

  LinhaDaFila copyWith({
    String? conferenciaId,
    String? chaveDeIdempotencia,
    EstadoDoEnvio? estado,
    int? tentativas,
    DateTime? proximaTentativaEm,
    DateTime? criadoEm,
    Value<String?> ultimoErro = const Value.absent(),
  }) => LinhaDaFila(
    conferenciaId: conferenciaId ?? this.conferenciaId,
    chaveDeIdempotencia: chaveDeIdempotencia ?? this.chaveDeIdempotencia,
    estado: estado ?? this.estado,
    tentativas: tentativas ?? this.tentativas,
    proximaTentativaEm: proximaTentativaEm ?? this.proximaTentativaEm,
    criadoEm: criadoEm ?? this.criadoEm,
    ultimoErro: ultimoErro.present ? ultimoErro.value : this.ultimoErro,
  );
  LinhaDaFila copyWithCompanion(FilaDeEnvioCompanion data) {
    return LinhaDaFila(
      conferenciaId: data.conferenciaId.present
          ? data.conferenciaId.value
          : this.conferenciaId,
      chaveDeIdempotencia: data.chaveDeIdempotencia.present
          ? data.chaveDeIdempotencia.value
          : this.chaveDeIdempotencia,
      estado: data.estado.present ? data.estado.value : this.estado,
      tentativas: data.tentativas.present
          ? data.tentativas.value
          : this.tentativas,
      proximaTentativaEm: data.proximaTentativaEm.present
          ? data.proximaTentativaEm.value
          : this.proximaTentativaEm,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      ultimoErro: data.ultimoErro.present
          ? data.ultimoErro.value
          : this.ultimoErro,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LinhaDaFila(')
          ..write('conferenciaId: $conferenciaId, ')
          ..write('chaveDeIdempotencia: $chaveDeIdempotencia, ')
          ..write('estado: $estado, ')
          ..write('tentativas: $tentativas, ')
          ..write('proximaTentativaEm: $proximaTentativaEm, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('ultimoErro: $ultimoErro')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    conferenciaId,
    chaveDeIdempotencia,
    estado,
    tentativas,
    proximaTentativaEm,
    criadoEm,
    ultimoErro,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LinhaDaFila &&
          other.conferenciaId == this.conferenciaId &&
          other.chaveDeIdempotencia == this.chaveDeIdempotencia &&
          other.estado == this.estado &&
          other.tentativas == this.tentativas &&
          other.proximaTentativaEm == this.proximaTentativaEm &&
          other.criadoEm == this.criadoEm &&
          other.ultimoErro == this.ultimoErro);
}

class FilaDeEnvioCompanion extends UpdateCompanion<LinhaDaFila> {
  final Value<String> conferenciaId;
  final Value<String> chaveDeIdempotencia;
  final Value<EstadoDoEnvio> estado;
  final Value<int> tentativas;
  final Value<DateTime> proximaTentativaEm;
  final Value<DateTime> criadoEm;
  final Value<String?> ultimoErro;
  final Value<int> rowid;
  const FilaDeEnvioCompanion({
    this.conferenciaId = const Value.absent(),
    this.chaveDeIdempotencia = const Value.absent(),
    this.estado = const Value.absent(),
    this.tentativas = const Value.absent(),
    this.proximaTentativaEm = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.ultimoErro = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FilaDeEnvioCompanion.insert({
    required String conferenciaId,
    required String chaveDeIdempotencia,
    required EstadoDoEnvio estado,
    required int tentativas,
    required DateTime proximaTentativaEm,
    required DateTime criadoEm,
    this.ultimoErro = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : conferenciaId = Value(conferenciaId),
       chaveDeIdempotencia = Value(chaveDeIdempotencia),
       estado = Value(estado),
       tentativas = Value(tentativas),
       proximaTentativaEm = Value(proximaTentativaEm),
       criadoEm = Value(criadoEm);
  static Insertable<LinhaDaFila> custom({
    Expression<String>? conferenciaId,
    Expression<String>? chaveDeIdempotencia,
    Expression<String>? estado,
    Expression<int>? tentativas,
    Expression<DateTime>? proximaTentativaEm,
    Expression<DateTime>? criadoEm,
    Expression<String>? ultimoErro,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (conferenciaId != null) 'conferencia_id': conferenciaId,
      if (chaveDeIdempotencia != null)
        'chave_de_idempotencia': chaveDeIdempotencia,
      if (estado != null) 'estado': estado,
      if (tentativas != null) 'tentativas': tentativas,
      if (proximaTentativaEm != null)
        'proxima_tentativa_em': proximaTentativaEm,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (ultimoErro != null) 'ultimo_erro': ultimoErro,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FilaDeEnvioCompanion copyWith({
    Value<String>? conferenciaId,
    Value<String>? chaveDeIdempotencia,
    Value<EstadoDoEnvio>? estado,
    Value<int>? tentativas,
    Value<DateTime>? proximaTentativaEm,
    Value<DateTime>? criadoEm,
    Value<String?>? ultimoErro,
    Value<int>? rowid,
  }) {
    return FilaDeEnvioCompanion(
      conferenciaId: conferenciaId ?? this.conferenciaId,
      chaveDeIdempotencia: chaveDeIdempotencia ?? this.chaveDeIdempotencia,
      estado: estado ?? this.estado,
      tentativas: tentativas ?? this.tentativas,
      proximaTentativaEm: proximaTentativaEm ?? this.proximaTentativaEm,
      criadoEm: criadoEm ?? this.criadoEm,
      ultimoErro: ultimoErro ?? this.ultimoErro,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (conferenciaId.present) {
      map['conferencia_id'] = Variable<String>(conferenciaId.value);
    }
    if (chaveDeIdempotencia.present) {
      map['chave_de_idempotencia'] = Variable<String>(
        chaveDeIdempotencia.value,
      );
    }
    if (estado.present) {
      map['estado'] = Variable<String>(
        $FilaDeEnvioTable.$converterestado.toSql(estado.value),
      );
    }
    if (tentativas.present) {
      map['tentativas'] = Variable<int>(tentativas.value);
    }
    if (proximaTentativaEm.present) {
      map['proxima_tentativa_em'] = Variable<DateTime>(
        proximaTentativaEm.value,
      );
    }
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (ultimoErro.present) {
      map['ultimo_erro'] = Variable<String>(ultimoErro.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FilaDeEnvioCompanion(')
          ..write('conferenciaId: $conferenciaId, ')
          ..write('chaveDeIdempotencia: $chaveDeIdempotencia, ')
          ..write('estado: $estado, ')
          ..write('tentativas: $tentativas, ')
          ..write('proximaTentativaEm: $proximaTentativaEm, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('ultimoErro: $ultimoErro, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$BancoLocal extends GeneratedDatabase {
  _$BancoLocal(QueryExecutor e) : super(e);
  $BancoLocalManager get managers => $BancoLocalManager(this);
  late final $ConferenciasTable conferencias = $ConferenciasTable(this);
  late final $LeiturasTable leituras = $LeiturasTable(this);
  late final $FilaDeEnvioTable filaDeEnvio = $FilaDeEnvioTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    conferencias,
    leituras,
    filaDeEnvio,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'conferencias',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('leituras', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'conferencias',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('fila_de_envio', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$ConferenciasTableCreateCompanionBuilder =
    ConferenciasCompanion Function({
      required String id,
      required String codigoDaSala,
      required String nomeDaSala,
      Value<String?> operador,
      required DateTime inicio,
      Value<DateTime?> fim,
      required Set<String> esperados,
      Value<int> rowid,
    });
typedef $$ConferenciasTableUpdateCompanionBuilder =
    ConferenciasCompanion Function({
      Value<String> id,
      Value<String> codigoDaSala,
      Value<String> nomeDaSala,
      Value<String?> operador,
      Value<DateTime> inicio,
      Value<DateTime?> fim,
      Value<Set<String>> esperados,
      Value<int> rowid,
    });

final class $$ConferenciasTableReferences
    extends
        BaseReferences<_$BancoLocal, $ConferenciasTable, LinhaDeConferencia> {
  $$ConferenciasTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LeiturasTable, List<LinhaDeLeitura>>
  _leiturasRefsTable(_$BancoLocal db) => MultiTypedResultKey.fromTable(
    db.leituras,
    aliasName: 'conferencias__id__leituras__conferencia_id',
  );

  $$LeiturasTableProcessedTableManager get leiturasRefs {
    final manager = $$LeiturasTableTableManager(
      $_db,
      $_db.leituras,
    ).filter((f) => f.conferenciaId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_leiturasRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FilaDeEnvioTable, List<LinhaDaFila>>
  _filaDeEnvioRefsTable(_$BancoLocal db) => MultiTypedResultKey.fromTable(
    db.filaDeEnvio,
    aliasName: 'conferencias__id__fila_de_envio__conferencia_id',
  );

  $$FilaDeEnvioTableProcessedTableManager get filaDeEnvioRefs {
    final manager = $$FilaDeEnvioTableTableManager(
      $_db,
      $_db.filaDeEnvio,
    ).filter((f) => f.conferenciaId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_filaDeEnvioRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ConferenciasTableFilterComposer
    extends Composer<_$BancoLocal, $ConferenciasTable> {
  $$ConferenciasTableFilterComposer({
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

  ColumnFilters<String> get codigoDaSala => $composableBuilder(
    column: $table.codigoDaSala,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nomeDaSala => $composableBuilder(
    column: $table.nomeDaSala,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operador => $composableBuilder(
    column: $table.operador,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fim => $composableBuilder(
    column: $table.fim,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Set<String>, Set<String>, String>
  get esperados => $composableBuilder(
    column: $table.esperados,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  Expression<bool> leiturasRefs(
    Expression<bool> Function($$LeiturasTableFilterComposer f) f,
  ) {
    final $$LeiturasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.leituras,
      getReferencedColumn: (t) => t.conferenciaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeiturasTableFilterComposer(
            $db: $db,
            $table: $db.leituras,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> filaDeEnvioRefs(
    Expression<bool> Function($$FilaDeEnvioTableFilterComposer f) f,
  ) {
    final $$FilaDeEnvioTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.filaDeEnvio,
      getReferencedColumn: (t) => t.conferenciaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FilaDeEnvioTableFilterComposer(
            $db: $db,
            $table: $db.filaDeEnvio,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConferenciasTableOrderingComposer
    extends Composer<_$BancoLocal, $ConferenciasTable> {
  $$ConferenciasTableOrderingComposer({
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

  ColumnOrderings<String> get codigoDaSala => $composableBuilder(
    column: $table.codigoDaSala,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nomeDaSala => $composableBuilder(
    column: $table.nomeDaSala,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operador => $composableBuilder(
    column: $table.operador,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fim => $composableBuilder(
    column: $table.fim,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get esperados => $composableBuilder(
    column: $table.esperados,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConferenciasTableAnnotationComposer
    extends Composer<_$BancoLocal, $ConferenciasTable> {
  $$ConferenciasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get codigoDaSala => $composableBuilder(
    column: $table.codigoDaSala,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nomeDaSala => $composableBuilder(
    column: $table.nomeDaSala,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operador =>
      $composableBuilder(column: $table.operador, builder: (column) => column);

  GeneratedColumn<DateTime> get inicio =>
      $composableBuilder(column: $table.inicio, builder: (column) => column);

  GeneratedColumn<DateTime> get fim =>
      $composableBuilder(column: $table.fim, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Set<String>, String> get esperados =>
      $composableBuilder(column: $table.esperados, builder: (column) => column);

  Expression<T> leiturasRefs<T extends Object>(
    Expression<T> Function($$LeiturasTableAnnotationComposer a) f,
  ) {
    final $$LeiturasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.leituras,
      getReferencedColumn: (t) => t.conferenciaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LeiturasTableAnnotationComposer(
            $db: $db,
            $table: $db.leituras,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> filaDeEnvioRefs<T extends Object>(
    Expression<T> Function($$FilaDeEnvioTableAnnotationComposer a) f,
  ) {
    final $$FilaDeEnvioTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.filaDeEnvio,
      getReferencedColumn: (t) => t.conferenciaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FilaDeEnvioTableAnnotationComposer(
            $db: $db,
            $table: $db.filaDeEnvio,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConferenciasTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $ConferenciasTable,
          LinhaDeConferencia,
          $$ConferenciasTableFilterComposer,
          $$ConferenciasTableOrderingComposer,
          $$ConferenciasTableAnnotationComposer,
          $$ConferenciasTableCreateCompanionBuilder,
          $$ConferenciasTableUpdateCompanionBuilder,
          (LinhaDeConferencia, $$ConferenciasTableReferences),
          LinhaDeConferencia,
          PrefetchHooks Function({bool leiturasRefs, bool filaDeEnvioRefs})
        > {
  $$ConferenciasTableTableManager(_$BancoLocal db, $ConferenciasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConferenciasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConferenciasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConferenciasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> codigoDaSala = const Value.absent(),
                Value<String> nomeDaSala = const Value.absent(),
                Value<String?> operador = const Value.absent(),
                Value<DateTime> inicio = const Value.absent(),
                Value<DateTime?> fim = const Value.absent(),
                Value<Set<String>> esperados = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConferenciasCompanion(
                id: id,
                codigoDaSala: codigoDaSala,
                nomeDaSala: nomeDaSala,
                operador: operador,
                inicio: inicio,
                fim: fim,
                esperados: esperados,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String codigoDaSala,
                required String nomeDaSala,
                Value<String?> operador = const Value.absent(),
                required DateTime inicio,
                Value<DateTime?> fim = const Value.absent(),
                required Set<String> esperados,
                Value<int> rowid = const Value.absent(),
              }) => ConferenciasCompanion.insert(
                id: id,
                codigoDaSala: codigoDaSala,
                nomeDaSala: nomeDaSala,
                operador: operador,
                inicio: inicio,
                fim: fim,
                esperados: esperados,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConferenciasTable, LinhaDeConferencia>(table),
                  $$ConferenciasTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({leiturasRefs = false, filaDeEnvioRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (leiturasRefs) db.leituras,
                    if (filaDeEnvioRefs) db.filaDeEnvio,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (leiturasRefs)
                        await $_getPrefetchedDataByColumns<
                          LinhaDeConferencia,
                          $ConferenciasTable,
                          LinhaDeLeitura,
                          $LeiturasTable
                        >(
                          currentTable: table,
                          referencedTable: $$ConferenciasTableReferences
                              ._leiturasRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ConferenciasTableReferences(
                                db,
                                table,
                                p0,
                              ).leiturasRefs,
                          currentColumn: 'id',
                          referencedColumn: 'conferencia_id',
                          typedResults: items,
                        ),
                      if (filaDeEnvioRefs)
                        await $_getPrefetchedDataByColumns<
                          LinhaDeConferencia,
                          $ConferenciasTable,
                          LinhaDaFila,
                          $FilaDeEnvioTable
                        >(
                          currentTable: table,
                          referencedTable: $$ConferenciasTableReferences
                              ._filaDeEnvioRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ConferenciasTableReferences(
                                db,
                                table,
                                p0,
                              ).filaDeEnvioRefs,
                          currentColumn: 'id',
                          referencedColumn: 'conferencia_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ConferenciasTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $ConferenciasTable,
      LinhaDeConferencia,
      $$ConferenciasTableFilterComposer,
      $$ConferenciasTableOrderingComposer,
      $$ConferenciasTableAnnotationComposer,
      $$ConferenciasTableCreateCompanionBuilder,
      $$ConferenciasTableUpdateCompanionBuilder,
      (LinhaDeConferencia, $$ConferenciasTableReferences),
      LinhaDeConferencia,
      PrefetchHooks Function({bool leiturasRefs, bool filaDeEnvioRefs})
    >;
typedef $$LeiturasTableCreateCompanionBuilder = LeiturasCompanion Function({
  required String conferenciaId,
  required String codigo,
  required OrigemDaTag origem,
  required DateTime primeiraLeitura,
  Value<int?> rssi,
  required int vezes,
  required int ordem,
  Value<int> rowid,
});
typedef $$LeiturasTableUpdateCompanionBuilder = LeiturasCompanion Function({
  Value<String> conferenciaId,
  Value<String> codigo,
  Value<OrigemDaTag> origem,
  Value<DateTime> primeiraLeitura,
  Value<int?> rssi,
  Value<int> vezes,
  Value<int> ordem,
  Value<int> rowid,
});

final class $$LeiturasTableReferences
    extends BaseReferences<_$BancoLocal, $LeiturasTable, LinhaDeLeitura> {
  $$LeiturasTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ConferenciasTable _conferenciaIdTable(_$BancoLocal db) =>
      db.conferencias.createAlias('leituras__conferencia_id__conferencias__id');

  $$ConferenciasTableProcessedTableManager get conferenciaId {
    final $_column = $_itemColumn<String>('conferencia_id')!;

    final manager = $$ConferenciasTableTableManager(
      $_db,
      $_db.conferencias,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_conferenciaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LeiturasTableFilterComposer
    extends Composer<_$BancoLocal, $LeiturasTable> {
  $$LeiturasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get codigo => $composableBuilder(
    column: $table.codigo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<OrigemDaTag, OrigemDaTag, String> get origem =>
      $composableBuilder(
        column: $table.origem,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get primeiraLeitura => $composableBuilder(
    column: $table.primeiraLeitura,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rssi => $composableBuilder(
    column: $table.rssi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get vezes => $composableBuilder(
    column: $table.vezes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ordem => $composableBuilder(
    column: $table.ordem,
    builder: (column) => ColumnFilters(column),
  );

  $$ConferenciasTableFilterComposer get conferenciaId {
    final $$ConferenciasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conferenciaId,
      referencedTable: $db.conferencias,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConferenciasTableFilterComposer(
            $db: $db,
            $table: $db.conferencias,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LeiturasTableOrderingComposer
    extends Composer<_$BancoLocal, $LeiturasTable> {
  $$LeiturasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get codigo => $composableBuilder(
    column: $table.codigo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origem => $composableBuilder(
    column: $table.origem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get primeiraLeitura => $composableBuilder(
    column: $table.primeiraLeitura,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rssi => $composableBuilder(
    column: $table.rssi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get vezes => $composableBuilder(
    column: $table.vezes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ordem => $composableBuilder(
    column: $table.ordem,
    builder: (column) => ColumnOrderings(column),
  );

  $$ConferenciasTableOrderingComposer get conferenciaId {
    final $$ConferenciasTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conferenciaId,
      referencedTable: $db.conferencias,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConferenciasTableOrderingComposer(
            $db: $db,
            $table: $db.conferencias,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LeiturasTableAnnotationComposer
    extends Composer<_$BancoLocal, $LeiturasTable> {
  $$LeiturasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get codigo =>
      $composableBuilder(column: $table.codigo, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OrigemDaTag, String> get origem =>
      $composableBuilder(column: $table.origem, builder: (column) => column);

  GeneratedColumn<DateTime> get primeiraLeitura => $composableBuilder(
    column: $table.primeiraLeitura,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rssi =>
      $composableBuilder(column: $table.rssi, builder: (column) => column);

  GeneratedColumn<int> get vezes =>
      $composableBuilder(column: $table.vezes, builder: (column) => column);

  GeneratedColumn<int> get ordem =>
      $composableBuilder(column: $table.ordem, builder: (column) => column);

  $$ConferenciasTableAnnotationComposer get conferenciaId {
    final $$ConferenciasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conferenciaId,
      referencedTable: $db.conferencias,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConferenciasTableAnnotationComposer(
            $db: $db,
            $table: $db.conferencias,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LeiturasTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $LeiturasTable,
          LinhaDeLeitura,
          $$LeiturasTableFilterComposer,
          $$LeiturasTableOrderingComposer,
          $$LeiturasTableAnnotationComposer,
          $$LeiturasTableCreateCompanionBuilder,
          $$LeiturasTableUpdateCompanionBuilder,
          (LinhaDeLeitura, $$LeiturasTableReferences),
          LinhaDeLeitura,
          PrefetchHooks Function({bool conferenciaId})
        > {
  $$LeiturasTableTableManager(_$BancoLocal db, $LeiturasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LeiturasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LeiturasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LeiturasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> conferenciaId = const Value.absent(),
                Value<String> codigo = const Value.absent(),
                Value<OrigemDaTag> origem = const Value.absent(),
                Value<DateTime> primeiraLeitura = const Value.absent(),
                Value<int?> rssi = const Value.absent(),
                Value<int> vezes = const Value.absent(),
                Value<int> ordem = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LeiturasCompanion(
                conferenciaId: conferenciaId,
                codigo: codigo,
                origem: origem,
                primeiraLeitura: primeiraLeitura,
                rssi: rssi,
                vezes: vezes,
                ordem: ordem,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String conferenciaId,
                required String codigo,
                required OrigemDaTag origem,
                required DateTime primeiraLeitura,
                Value<int?> rssi = const Value.absent(),
                required int vezes,
                required int ordem,
                Value<int> rowid = const Value.absent(),
              }) => LeiturasCompanion.insert(
                conferenciaId: conferenciaId,
                codigo: codigo,
                origem: origem,
                primeiraLeitura: primeiraLeitura,
                rssi: rssi,
                vezes: vezes,
                ordem: ordem,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LeiturasTable, LinhaDeLeitura>(table),
                  $$LeiturasTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({conferenciaId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (conferenciaId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.conferenciaId,
                        referencedTable: $$LeiturasTableReferences
                            ._conferenciaIdTable(db),
                        referencedColumn: $$LeiturasTableReferences
                            ._conferenciaIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LeiturasTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $LeiturasTable,
      LinhaDeLeitura,
      $$LeiturasTableFilterComposer,
      $$LeiturasTableOrderingComposer,
      $$LeiturasTableAnnotationComposer,
      $$LeiturasTableCreateCompanionBuilder,
      $$LeiturasTableUpdateCompanionBuilder,
      (LinhaDeLeitura, $$LeiturasTableReferences),
      LinhaDeLeitura,
      PrefetchHooks Function({bool conferenciaId})
    >;
typedef $$FilaDeEnvioTableCreateCompanionBuilder =
    FilaDeEnvioCompanion Function({
      required String conferenciaId,
      required String chaveDeIdempotencia,
      required EstadoDoEnvio estado,
      required int tentativas,
      required DateTime proximaTentativaEm,
      required DateTime criadoEm,
      Value<String?> ultimoErro,
      Value<int> rowid,
    });
typedef $$FilaDeEnvioTableUpdateCompanionBuilder =
    FilaDeEnvioCompanion Function({
      Value<String> conferenciaId,
      Value<String> chaveDeIdempotencia,
      Value<EstadoDoEnvio> estado,
      Value<int> tentativas,
      Value<DateTime> proximaTentativaEm,
      Value<DateTime> criadoEm,
      Value<String?> ultimoErro,
      Value<int> rowid,
    });

final class $$FilaDeEnvioTableReferences
    extends BaseReferences<_$BancoLocal, $FilaDeEnvioTable, LinhaDaFila> {
  $$FilaDeEnvioTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ConferenciasTable _conferenciaIdTable(_$BancoLocal db) => db
      .conferencias
      .createAlias('fila_de_envio__conferencia_id__conferencias__id');

  $$ConferenciasTableProcessedTableManager get conferenciaId {
    final $_column = $_itemColumn<String>('conferencia_id')!;

    final manager = $$ConferenciasTableTableManager(
      $_db,
      $_db.conferencias,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_conferenciaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FilaDeEnvioTableFilterComposer
    extends Composer<_$BancoLocal, $FilaDeEnvioTable> {
  $$FilaDeEnvioTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get chaveDeIdempotencia => $composableBuilder(
    column: $table.chaveDeIdempotencia,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EstadoDoEnvio, EstadoDoEnvio, String>
  get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get tentativas => $composableBuilder(
    column: $table.tentativas,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get proximaTentativaEm => $composableBuilder(
    column: $table.proximaTentativaEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ultimoErro => $composableBuilder(
    column: $table.ultimoErro,
    builder: (column) => ColumnFilters(column),
  );

  $$ConferenciasTableFilterComposer get conferenciaId {
    final $$ConferenciasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conferenciaId,
      referencedTable: $db.conferencias,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConferenciasTableFilterComposer(
            $db: $db,
            $table: $db.conferencias,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FilaDeEnvioTableOrderingComposer
    extends Composer<_$BancoLocal, $FilaDeEnvioTable> {
  $$FilaDeEnvioTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get chaveDeIdempotencia => $composableBuilder(
    column: $table.chaveDeIdempotencia,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tentativas => $composableBuilder(
    column: $table.tentativas,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get proximaTentativaEm => $composableBuilder(
    column: $table.proximaTentativaEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ultimoErro => $composableBuilder(
    column: $table.ultimoErro,
    builder: (column) => ColumnOrderings(column),
  );

  $$ConferenciasTableOrderingComposer get conferenciaId {
    final $$ConferenciasTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conferenciaId,
      referencedTable: $db.conferencias,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConferenciasTableOrderingComposer(
            $db: $db,
            $table: $db.conferencias,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FilaDeEnvioTableAnnotationComposer
    extends Composer<_$BancoLocal, $FilaDeEnvioTable> {
  $$FilaDeEnvioTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get chaveDeIdempotencia => $composableBuilder(
    column: $table.chaveDeIdempotencia,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<EstadoDoEnvio, String> get estado =>
      $composableBuilder(column: $table.estado, builder: (column) => column);

  GeneratedColumn<int> get tentativas => $composableBuilder(
    column: $table.tentativas,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get proximaTentativaEm => $composableBuilder(
    column: $table.proximaTentativaEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<String> get ultimoErro => $composableBuilder(
    column: $table.ultimoErro,
    builder: (column) => column,
  );

  $$ConferenciasTableAnnotationComposer get conferenciaId {
    final $$ConferenciasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conferenciaId,
      referencedTable: $db.conferencias,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConferenciasTableAnnotationComposer(
            $db: $db,
            $table: $db.conferencias,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FilaDeEnvioTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $FilaDeEnvioTable,
          LinhaDaFila,
          $$FilaDeEnvioTableFilterComposer,
          $$FilaDeEnvioTableOrderingComposer,
          $$FilaDeEnvioTableAnnotationComposer,
          $$FilaDeEnvioTableCreateCompanionBuilder,
          $$FilaDeEnvioTableUpdateCompanionBuilder,
          (LinhaDaFila, $$FilaDeEnvioTableReferences),
          LinhaDaFila,
          PrefetchHooks Function({bool conferenciaId})
        > {
  $$FilaDeEnvioTableTableManager(_$BancoLocal db, $FilaDeEnvioTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FilaDeEnvioTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FilaDeEnvioTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FilaDeEnvioTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> conferenciaId = const Value.absent(),
                Value<String> chaveDeIdempotencia = const Value.absent(),
                Value<EstadoDoEnvio> estado = const Value.absent(),
                Value<int> tentativas = const Value.absent(),
                Value<DateTime> proximaTentativaEm = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<String?> ultimoErro = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FilaDeEnvioCompanion(
                conferenciaId: conferenciaId,
                chaveDeIdempotencia: chaveDeIdempotencia,
                estado: estado,
                tentativas: tentativas,
                proximaTentativaEm: proximaTentativaEm,
                criadoEm: criadoEm,
                ultimoErro: ultimoErro,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String conferenciaId,
                required String chaveDeIdempotencia,
                required EstadoDoEnvio estado,
                required int tentativas,
                required DateTime proximaTentativaEm,
                required DateTime criadoEm,
                Value<String?> ultimoErro = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FilaDeEnvioCompanion.insert(
                conferenciaId: conferenciaId,
                chaveDeIdempotencia: chaveDeIdempotencia,
                estado: estado,
                tentativas: tentativas,
                proximaTentativaEm: proximaTentativaEm,
                criadoEm: criadoEm,
                ultimoErro: ultimoErro,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FilaDeEnvioTable, LinhaDaFila>(table),
                  $$FilaDeEnvioTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({conferenciaId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (conferenciaId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.conferenciaId,
                        referencedTable: $$FilaDeEnvioTableReferences
                            ._conferenciaIdTable(db),
                        referencedColumn: $$FilaDeEnvioTableReferences
                            ._conferenciaIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$FilaDeEnvioTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $FilaDeEnvioTable,
      LinhaDaFila,
      $$FilaDeEnvioTableFilterComposer,
      $$FilaDeEnvioTableOrderingComposer,
      $$FilaDeEnvioTableAnnotationComposer,
      $$FilaDeEnvioTableCreateCompanionBuilder,
      $$FilaDeEnvioTableUpdateCompanionBuilder,
      (LinhaDaFila, $$FilaDeEnvioTableReferences),
      LinhaDaFila,
      PrefetchHooks Function({bool conferenciaId})
    >;

class $BancoLocalManager {
  final _$BancoLocal _db;
  $BancoLocalManager(this._db);
  $$ConferenciasTableTableManager get conferencias =>
      $$ConferenciasTableTableManager(_db, _db.conferencias);
  $$LeiturasTableTableManager get leituras =>
      $$LeiturasTableTableManager(_db, _db.leituras);
  $$FilaDeEnvioTableTableManager get filaDeEnvio =>
      $$FilaDeEnvioTableTableManager(_db, _db.filaDeEnvio);
}
