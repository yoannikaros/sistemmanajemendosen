import 'dart:async';
import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();
  static DatabaseHelper get instance => _instance;

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }
  
  // Method untuk memastikan tabel jadwal_kelas ada
  Future<void> ensureJadwalKelasTable() async {
    final db = await database;
    
    try {
      // Cek apakah tabel jadwal_kelas sudah ada
      final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='jadwal_kelas'");
      
      if (tables.isEmpty) {
        // print('Creating jadwal_kelas table...');
        await db.execute('''
          CREATE TABLE jadwal_kelas (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kelas_id INTEGER NOT NULL,
            hari TEXT NOT NULL,
            jam_mulai TEXT NOT NULL,
            jam_selesai TEXT NOT NULL,
            ruang TEXT,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (kelas_id) REFERENCES kelas (id)
          )
        ''');
        // print('jadwal_kelas table created successfully');
        
        // Migrasi data jadwal dari tabel kelas ke jadwal_kelas
        final kelasWithSchedule = await db.rawQuery('''
          SELECT id, hari, jam_mulai, jam_selesai, ruang 
          FROM kelas 
          WHERE hari IS NOT NULL AND jam_mulai IS NOT NULL AND jam_selesai IS NOT NULL
        ''');
        
        for (final kelas in kelasWithSchedule) {
          await db.insert('jadwal_kelas', {
            'kelas_id': kelas['id'],
            'hari': kelas['hari'],
            'jam_mulai': kelas['jam_mulai'],
            'jam_selesai': kelas['jam_selesai'],
            'ruang': kelas['ruang'],
          });
        }
        
        // print('Migrated ${kelasWithSchedule.length} schedules to jadwal_kelas table');
      }
      // Table already exists, no need to log
    } catch (e) {
      // print('Error ensuring jadwal_kelas table: $e');
    }
  }
  
  // Method untuk menghapus database dan membuat ulang
  Future<void> resetDatabase() async {
    print('Starting database reset process...');
    // Tutup database jika terbuka
    if (_database != null) {
      try {
        await _database!.close();
        print('Existing database connection closed');
      } catch (e) {
        print('Error closing database: $e');
      }
      _database = null;
    }
    
    // Hapus file database
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, 'dosen_activity.db');
    print('Database path to delete: $path');
    
    try {
      if (await File(path).exists()) {
        await File(path).delete();
        print('Database file successfully deleted');
      } else {
        print('Database file does not exist, nothing to delete');
      }
      
      // Verifikasi bahwa file benar-benar terhapus
      if (await File(path).exists()) {
        print('WARNING: Database file still exists after deletion attempt');
      } else {
        print('Verified: Database file no longer exists');
      }
    } catch (e) {
      print('Error deleting database file: $e');
      // Jika gagal menghapus, coba dengan cara lain
      try {
        final file = File(path);
        if (await file.exists()) {
          // Coba tulis file kosong untuk menimpa file yang ada
          await file.writeAsString('', flush: true);
          print('Database file overwritten with empty content');
        }
      } catch (e2) {
        print('Error overwriting database file: $e2');
      }
    }
    
    // Tunggu sebentar untuk memastikan sistem file diperbarui
    await Future.delayed(const Duration(milliseconds: 500));
    
    // Inisialisasi database baru
    try {
      print('Creating new database...');
      _database = await openDatabase(
        path,
        version: 12,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onOpen: (db) async {
          // Enable foreign keys
          await db.execute('PRAGMA foreign_keys = ON');
          print('New database opened successfully');
        },
      );
      print('New database successfully created');
    } catch (e) {
      print('Error creating new database: $e');
      rethrow;
    }
  }
  
  // Method untuk memaksa menambahkan kolom file_pdf jika belum ada
  Future<void> ensureFilePdfColumn() async {
    final db = await database;
    
    try {
      // Cek apakah kolom file_pdf sudah ada di tabel tugas_kelas
      final result = await db.rawQuery('PRAGMA table_info(tugas_kelas)');
      bool hasFilePdfColumn = false;
      
      for (var column in result) {
        if (column['name'] == 'file_pdf') {
          hasFilePdfColumn = true;
          break;
        }
      }
      
      // Jika kolom belum ada, tambahkan
      if (!hasFilePdfColumn) {
        await db.execute('ALTER TABLE tugas_kelas ADD COLUMN file_pdf TEXT');
        // print('Berhasil menambahkan kolom file_pdf ke tabel tugas_kelas');
      } else {
        // print('Kolom file_pdf sudah ada di tabel tugas_kelas');
      }
    } catch (e) {
      // print('Error saat memastikan kolom file_pdf: $e');
    }
  }
  
  // Method untuk memastikan kolom proses_kerja dan hasil_kerja ada
  Future<void> ensureProsesHasilKerjaColumns() async {
    final db = await database;
    
    try {
      // Cek apakah kolom proses_kerja dan hasil_kerja sudah ada di tabel nilai_kelas
      final result = await db.rawQuery('PRAGMA table_info(nilai_kelas)');
      bool hasProsesKerjaColumn = false;
      bool hasHasilKerjaColumn = false;
      
      for (var column in result) {
        if (column['name'] == 'proses_kerja') {
          hasProsesKerjaColumn = true;
        }
        if (column['name'] == 'hasil_kerja') {
          hasHasilKerjaColumn = true;
        }
      }
      
      // Tambahkan kolom yang belum ada
      if (!hasProsesKerjaColumn) {
        await db.execute('ALTER TABLE nilai_kelas ADD COLUMN proses_kerja REAL DEFAULT 0');
        // print('Berhasil menambahkan kolom proses_kerja ke tabel nilai_kelas');
      }
      
      if (!hasHasilKerjaColumn) {
        await db.execute('ALTER TABLE nilai_kelas ADD COLUMN hasil_kerja REAL DEFAULT 0');
        // print('Berhasil menambahkan kolom hasil_kerja ke tabel nilai_kelas');
      }
      
      if (hasProsesKerjaColumn && hasHasilKerjaColumn) {
        // print('Kolom proses_kerja dan hasil_kerja sudah ada di tabel nilai_kelas');
      }
    } catch (e) {
      // print('Error saat memastikan kolom proses_kerja dan hasil_kerja: $e');
    }
  }
  
  // Method untuk memperbaiki foreign key constraint pada tabel nilai_tugas

  // Method untuk memastikan kolom kategori ada di tabel tugas_kelas
  Future<void> ensureKategoriColumn() async {
    final db = await database;
    
    try {
      print('Checking if kategori column exists in tugas_kelas table...');
      // Cek apakah tabel tugas_kelas ada
      final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='tugas_kelas'");
      
      if (tables.isEmpty) {
        print('tugas_kelas table does not exist, creating it...');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS tugas_kelas(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            id_kelas INTEGER,
            judul TEXT,
            deskripsi TEXT,
            deadline TEXT,
            file_path TEXT,
            file_pdf TEXT,
            kategori TEXT DEFAULT "Tugas Biasa",
            FOREIGN KEY (id_kelas) REFERENCES kelas(id) ON DELETE CASCADE
          )
        ''');
        print('tugas_kelas table created successfully');
        return;
      }
      
      // Cek apakah kolom kategori sudah ada di tabel tugas_kelas
      final result = await db.rawQuery('PRAGMA table_info(tugas_kelas)');
      bool hasKategoriColumn = false;
      
      // Log semua kolom untuk debugging
      print('Columns in tugas_kelas table:');
      for (var column in result) {
        print('Column: ${column['name']} (${column['type']})');
        if (column['name'] == 'kategori') {
          hasKategoriColumn = true;
        }
      }
      
      // Jika kolom belum ada, tambahkan
      if (!hasKategoriColumn) {
        print('Adding kategori column to tugas_kelas table...');
        await db.execute('ALTER TABLE tugas_kelas ADD COLUMN kategori TEXT DEFAULT "Tugas Biasa"');
        print('kategori column added successfully');
        
        // Verifikasi bahwa kolom telah ditambahkan
        final verifyResult = await db.rawQuery('PRAGMA table_info(tugas_kelas)');
        bool columnAdded = verifyResult.any((column) => column['name'] == 'kategori');
        
        if (columnAdded) {
          print('Verified: kategori column now exists');
        } else {
          print('WARNING: kategori column still does not exist after adding it');
        }
      } else {
        print('kategori column already exists');
      }
    } catch (e) {
      print('Error ensuring kategori column: $e');
      
      // Coba pendekatan alternatif jika terjadi error
      try {
        print('Trying alternative approach to ensure kategori column...');
        await db.execute('ALTER TABLE tugas_kelas ADD COLUMN IF NOT EXISTS kategori TEXT DEFAULT "Tugas Biasa"');
        print('Alternative approach completed');
      } catch (e2) {
        print('Alternative approach also failed: $e2');
      }
    }
  }
  
  // Method untuk backup database
  Future<Map<String, dynamic>> exportDatabaseData() async {
    final db = await database;
    
    // Get all table names
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
    );
    
    Map<String, List<Map<String, dynamic>>> backupData = {};
    
    // Export data from each table
    for (var table in tables) {
      final tableName = table['name'] as String;
      final data = await db.query(tableName);
      backupData[tableName] = data;
    }
    
    return {
      'version': 1,
      'database_version': 7,
      'timestamp': DateTime.now().toIso8601String(),
      'data': backupData,
    };
  }
  
  // Method untuk restore database
  Future<void> importDatabaseData(Map<String, dynamic> backupData) async {
    final db = await database;
    
    // Validate backup format
    if (!backupData.containsKey('data')) {
      throw Exception('Format file backup tidak valid');
    }
    
    // Start transaction
    await db.transaction((txn) async {
      // Get all table names
      final tables = await txn.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
      );
      
      // Clear existing data
      for (var table in tables) {
        final tableName = table['name'] as String;
        await txn.delete(tableName);
      }
      
      // Restore data
      final data = backupData['data'] as Map<String, dynamic>;
      
      for (var tableName in data.keys) {
        final tableData = data[tableName] as List<dynamic>;
        
        for (var row in tableData) {
          try {
            await txn.insert(tableName, Map<String, dynamic>.from(row));
          } catch (e) {
            // print('Error inserting data to $tableName: $e');
            // Continue with other rows
          }
        }
      }
    });
  }
  
  // Method untuk mendapatkan informasi database
  Future<Map<String, dynamic>> getDatabaseInfo() async {
    final db = await database;
    
    // Get all table names and row counts
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
    );
    
    Map<String, int> tableCounts = {};
    int totalRows = 0;
    
    for (var table in tables) {
      final tableName = table['name'] as String;
      final result = await db.rawQuery('SELECT COUNT(*) as count FROM $tableName');
      final count = result.first['count'] as int;
      tableCounts[tableName] = count;
      totalRows += count;
    }
    
    return {
      'total_tables': tables.length,
      'total_rows': totalRows,
      'table_counts': tableCounts,
      'database_version': 7,
    };
  }

  Future<Database> _initDatabase() async {
    try {
      Directory documentsDirectory = await getApplicationDocumentsDirectory();
      String path = join(documentsDirectory.path, 'dosen_activity.db');
      
      // Tambahkan log untuk debugging
      print('Initializing database at path: $path');
      
      // Cek apakah file database sudah ada
      bool dbExists = await File(path).exists();
      print('Database exists: $dbExists');
      
      final db = await openDatabase(
        path,
        version: 12,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onOpen: (db) async {
          // Enable foreign keys
          await db.execute('PRAGMA foreign_keys = ON');
          print('Database opened successfully');
        },
      );
      
      // Pastikan kolom kategori ada di tabel tugas_kelas - akan dipanggil secara terpisah
      // untuk menghindari rekursi
      
      return db;
    } catch (e) {
      print('Error initializing database: $e');
      // Tambahkan informasi lebih detail tentang error
      if (e is DatabaseException) {
        print('Database error code: ${e.getResultCode()}');
      }
      
      // Coba reset database jika terjadi error fatal
      try {
        print('Attempting to reset database after error...');
        await resetDatabase();
        print('Database reset successful');
        
        // Coba inisialisasi ulang setelah reset
        Directory documentsDirectory = await getApplicationDocumentsDirectory();
        String path = join(documentsDirectory.path, 'dosen_activity.db');
        return await openDatabase(
          path,
          version: 12,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
          onOpen: (db) async {
            // Enable foreign keys
            await db.execute('PRAGMA foreign_keys = ON');
            print('Database reopened successfully after reset');
          },
        );
      } catch (resetError) {
        print('Error resetting database: $resetError');
        rethrow;
      }
    }
  }
  
  // Method untuk menghandle upgrade database
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // print('Upgrading database from version $oldVersion to $newVersion');
    
    if (oldVersion < 2) {
      // Tambahkan kolom status ke tabel kehadiran_kelas
      try {
        await db.execute('ALTER TABLE kehadiran_kelas ADD COLUMN status TEXT');
        // print('Berhasil menambahkan kolom status ke tabel kehadiran_kelas');
      } catch (e) {
        // print('Error saat menambahkan kolom status: $e');
      }
      
      // Tambahkan kolom keterangan_uts dan keterangan_uas ke tabel nilai_kelas jika tabelnya ada
      try {
        // Periksa apakah tabel nilai_kelas sudah ada
        final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='nilai_kelas'");
        if (tables.isNotEmpty) {
          // Tambahkan kolom keterangan_uts jika belum ada
          try {
            await db.execute('ALTER TABLE nilai_kelas ADD COLUMN keterangan_uts TEXT');
            // print('Berhasil menambahkan kolom keterangan_uts ke tabel nilai_kelas');
          } catch (e) {
            // print('Kolom keterangan_uts mungkin sudah ada: $e');
          }
          
          // Tambahkan kolom keterangan_uas jika belum ada
          try {
            await db.execute('ALTER TABLE nilai_kelas ADD COLUMN keterangan_uas TEXT');
            // print('Berhasil menambahkan kolom keterangan_uas ke tabel nilai_kelas');
          } catch (e) {
            // print('Kolom keterangan_uas mungkin sudah ada: $e');
          }
        }
      } catch (e) {
        // print('Error saat memeriksa atau mengubah tabel nilai_kelas: $e');
      }
    }
    
    if (oldVersion < 3) {
      // Tambahkan kolom jam, hari, dan ruangan ke tabel kelas
      try {
        // Periksa apakah tabel kelas sudah ada
        final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='kelas'");
        if (tables.isNotEmpty) {
          // Tambahkan kolom jam_mulai jika belum ada
          try {
            await db.execute('ALTER TABLE kelas ADD COLUMN jam_mulai TEXT');
            // print('Berhasil menambahkan kolom jam_mulai ke tabel kelas');
          } catch (e) {
            // print('Kolom jam_mulai mungkin sudah ada: $e');
          }
          
          // Tambahkan kolom jam_selesai jika belum ada
          try {
            await db.execute('ALTER TABLE kelas ADD COLUMN jam_selesai TEXT');
            // print('Berhasil menambahkan kolom jam_selesai ke tabel kelas');
          } catch (e) {
            // print('Kolom jam_selesai mungkin sudah ada: $e');
          }
          
          // Tambahkan kolom hari jika belum ada
          try {
            await db.execute('ALTER TABLE kelas ADD COLUMN hari TEXT');
            // print('Berhasil menambahkan kolom hari ke tabel kelas');
          } catch (e) {
            // print('Kolom hari mungkin sudah ada: $e');
          }
          
          // Tambahkan kolom ruang jika belum ada
          try {
            await db.execute('ALTER TABLE kelas ADD COLUMN ruang TEXT');
            // print('Berhasil menambahkan kolom ruang ke tabel kelas');
          } catch (e) {
            // print('Kolom ruang mungkin sudah ada: $e');
          }
        }
      } catch (e) {
        // print('Error saat memeriksa atau mengubah tabel kelas: $e');
      }

      // Tambahkan kolom skala_penilaian ke tabel bobot_penilaian
      try {
        // Periksa apakah tabel bobot_penilaian sudah ada
        final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='bobot_penilaian'");
        if (tables.isNotEmpty) {
          // Tambahkan kolom skala_penilaian jika belum ada
          try {
            await db.execute('ALTER TABLE bobot_penilaian ADD COLUMN skala_penilaian TEXT DEFAULT "ABCDE"');
            // print('Berhasil menambahkan kolom skala_penilaian ke tabel bobot_penilaian');
          } catch (e) {
            // print('Kolom skala_penilaian mungkin sudah ada: $e');
          }
        }
      } catch (e) {
        // print('Error saat memeriksa atau mengubah tabel bobot_penilaian: $e');
      }
    }
    
    if (oldVersion < 4) {
      // print('Upgrading to version 4: Adding penelitian tables');
      
      // Buat tabel penelitian jika belum ada
      try {
        final penelitianTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='penelitian'");
        if (penelitianTables.isEmpty) {
          await db.execute('''
            CREATE TABLE penelitian (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              judul TEXT NOT NULL,
              deskripsi TEXT,
              target TEXT,
              progress INTEGER DEFAULT 0,
              status TEXT DEFAULT 'Aktif',
              created_at TEXT DEFAULT CURRENT_TIMESTAMP
            )
          ''');
          // print('Berhasil membuat tabel penelitian');
        }
      } catch (e) {
        // print('Error saat membuat tabel penelitian: $e');
      }
      
      // Buat tabel catatan_penelitian jika belum ada
      try {
        final catatanTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='catatan_penelitian'");
        if (catatanTables.isEmpty) {
          await db.execute('''
            CREATE TABLE catatan_penelitian (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              penelitian_id INTEGER,
              catatan TEXT,
              tanggal TEXT,
              created_at TEXT DEFAULT CURRENT_TIMESTAMP,
              FOREIGN KEY (penelitian_id) REFERENCES penelitian (id)
            )
          ''');
          // print('Berhasil membuat tabel catatan_penelitian');
        }
      } catch (e) {
        // print('Error saat membuat tabel catatan_penelitian: $e');
      }
      
      // Buat tabel dokumen_penelitian jika belum ada
      try {
        final dokumenTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='dokumen_penelitian'");
        if (dokumenTables.isEmpty) {
          await db.execute('''
            CREATE TABLE dokumen_penelitian (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              penelitian_id INTEGER,
              nama TEXT,
              file_path TEXT,
              deskripsi TEXT,
              tanggal_upload TEXT,
              created_at TEXT DEFAULT CURRENT_TIMESTAMP,
              FOREIGN KEY (penelitian_id) REFERENCES penelitian (id)
            )
          ''');
          // print('Berhasil membuat tabel dokumen_penelitian');
        }
      } catch (e) {
        // print('Error saat membuat tabel dokumen_penelitian: $e');
      }
      
      // Buat tabel progress_penelitian jika belum ada
      try {
        final progressTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='progress_penelitian'");
        if (progressTables.isEmpty) {
          await db.execute('''
            CREATE TABLE progress_penelitian (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              penelitian_id INTEGER,
              tahapan TEXT,
              catatan TEXT,
              tanggal TEXT,
              selesai INTEGER DEFAULT 0,
              created_at TEXT DEFAULT CURRENT_TIMESTAMP,
              FOREIGN KEY (penelitian_id) REFERENCES penelitian (id)
            )
          ''');
          // print('Berhasil membuat tabel progress_penelitian');
        }
      } catch (e) {
        // print('Error saat membuat tabel progress_penelitian: $e');
      }
    }
    
    if (oldVersion < 5) {
      // print('Upgrading to version 5: Adding file_pdf column to tugas tables');
      
      // Tambahkan kolom file_pdf ke tabel tugas
      try {
        final tugasTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='tugas'");
        if (tugasTables.isNotEmpty) {
          try {
            await db.execute('ALTER TABLE tugas ADD COLUMN file_pdf TEXT');
            // print('Berhasil menambahkan kolom file_pdf ke tabel tugas');
          } catch (e) {
            // print('Kolom file_pdf mungkin sudah ada di tabel tugas: $e');
          }
        }
      } catch (e) {
        // print('Error saat memeriksa atau mengubah tabel tugas: $e');
      }
      
      // Tambahkan kolom file_pdf ke tabel tugas_kelas
      try {
        final tugasKelasTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='tugas_kelas'");
        if (tugasKelasTables.isNotEmpty) {
          try {
            await db.execute('ALTER TABLE tugas_kelas ADD COLUMN file_pdf TEXT');
            // print('Berhasil menambahkan kolom file_pdf ke tabel tugas_kelas');
          } catch (e) {
            // print('Kolom file_pdf mungkin sudah ada di tabel tugas_kelas: $e');
          }
        }
      } catch (e) {
        // print('Error saat memeriksa atau mengubah tabel tugas_kelas: $e');
      }
    }
    
    if (oldVersion < 6) {
      // print('Upgrading to version 6: Adding foto_path column to log_bimbingan and kelas tables');
      
      // Tambahkan kolom foto_path ke tabel log_bimbingan
      try {
        final logBimbinganTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='log_bimbingan'");
        if (logBimbinganTables.isNotEmpty) {
          try {
            await db.execute('ALTER TABLE log_bimbingan ADD COLUMN foto_path TEXT');
            // print('Berhasil menambahkan kolom foto_path ke tabel log_bimbingan');
          } catch (e) {
            // print('Kolom foto_path mungkin sudah ada di tabel log_bimbingan: $e');
          }
        }
      } catch (e) {
        // print('Error saat memeriksa atau mengubah tabel log_bimbingan: $e');
      }
      
      // Tambahkan kolom foto_path ke tabel kelas
      try {
        final kelasTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='kelas'");
        if (kelasTables.isNotEmpty) {
          try {
            await db.execute('ALTER TABLE kelas ADD COLUMN foto_path TEXT');
            // print('Berhasil menambahkan kolom foto_path ke tabel kelas');
          } catch (e) {
            // print('Kolom foto_path mungkin sudah ada di tabel kelas: $e');
          }
        }
      } catch (e) {
        // print('Error saat memeriksa atau mengubah tabel kelas: $e');
      }
    }
    
    if (oldVersion < 7) {
      // print('Upgrading to version 7: Adding dokumentasi_kelas table');
      
      // Buat tabel dokumentasi_kelas jika belum ada
      try {
        final dokumentasiTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='dokumentasi_kelas'");
        if (dokumentasiTables.isEmpty) {
          await db.execute('''
            CREATE TABLE dokumentasi_kelas (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              kelas_id INTEGER NOT NULL,
              pertemuan_id INTEGER NOT NULL,
              judul TEXT NOT NULL,
              deskripsi TEXT,
              foto_path TEXT,
              tanggal_dibuat TEXT NOT NULL,
              tanggal_diperbarui TEXT,
              FOREIGN KEY (kelas_id) REFERENCES kelas (id),
              FOREIGN KEY (pertemuan_id) REFERENCES pertemuan (id)
            )
          ''');
          // print('Berhasil membuat tabel dokumentasi_kelas');
        }
      } catch (e) {
        // print('Error saat membuat tabel dokumentasi_kelas: $e');
      }
    }
    
    if (oldVersion < 8) {
      // print('Upgrading to version 8: Adding jadwal_kelas table and migrating schedule data');
      
      // Buat tabel jadwal_kelas jika belum ada
      try {
        final jadwalTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='jadwal_kelas'");
        if (jadwalTables.isEmpty) {
          await db.execute('''
            CREATE TABLE jadwal_kelas (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              kelas_id INTEGER NOT NULL,
              hari TEXT NOT NULL,
              jam_mulai TEXT NOT NULL,
              jam_selesai TEXT NOT NULL,
              ruang TEXT,
              created_at TEXT DEFAULT CURRENT_TIMESTAMP,
              FOREIGN KEY (kelas_id) REFERENCES kelas (id)
            )
          ''');
          // print('Berhasil membuat tabel jadwal_kelas');
          
          // Migrasi data jadwal dari tabel kelas ke jadwal_kelas
          final kelasWithSchedule = await db.rawQuery('''
            SELECT id, hari, jam_mulai, jam_selesai, ruang 
            FROM kelas 
            WHERE hari IS NOT NULL AND jam_mulai IS NOT NULL AND jam_selesai IS NOT NULL
          ''');
          
          for (final kelas in kelasWithSchedule) {
            await db.insert('jadwal_kelas', {
              'kelas_id': kelas['id'],
              'hari': kelas['hari'],
              'jam_mulai': kelas['jam_mulai'],
              'jam_selesai': kelas['jam_selesai'],
              'ruang': kelas['ruang'],
            });
          }
          
          // print('Berhasil migrasi ${kelasWithSchedule.length} jadwal kelas');
        }
      } catch (e) {
        // print('Error saat membuat tabel jadwal_kelas atau migrasi data: $e');
      }
    }
    
    if (oldVersion < 9) {
      // print('Upgrading to version 9: Adding catatan_terjadwal table');
      
      // Buat tabel catatan_terjadwal jika belum ada
      try {
        final catatanTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='catatan_terjadwal'");
        if (catatanTables.isEmpty) {
          await db.execute('''
            CREATE TABLE catatan_terjadwal (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              judul TEXT NOT NULL,
              isi TEXT NOT NULL,
              kategori TEXT NOT NULL,
              tanggal TEXT,
              waktu_pengingat TEXT,
              is_selesai INTEGER DEFAULT 0,
              created_at TEXT DEFAULT CURRENT_TIMESTAMP,
              updated_at TEXT
            )
          ''');
          // print('Berhasil membuat tabel catatan_terjadwal');
        }
      } catch (e) {
        // print('Error saat membuat tabel catatan_terjadwal: $e');
      }
    }
    
    if (oldVersion < 10) {
      // print('Upgrading to version 10: Adding looping features to catatan_terjadwal');
      
      // Tambahkan kolom looping ke tabel catatan_terjadwal
      try {
        // Cek apakah kolom is_looping sudah ada
        final result = await db.rawQuery('PRAGMA table_info(catatan_terjadwal)');
        bool hasLoopingColumns = false;
        
        for (var column in result) {
          if (column['name'] == 'is_looping') {
            hasLoopingColumns = true;
            break;
          }
        }
        
        if (!hasLoopingColumns) {
          await db.execute('ALTER TABLE catatan_terjadwal ADD COLUMN is_looping INTEGER DEFAULT 0');
          await db.execute('ALTER TABLE catatan_terjadwal ADD COLUMN loop_type TEXT');
          await db.execute('ALTER TABLE catatan_terjadwal ADD COLUMN loop_days TEXT');
          await db.execute('ALTER TABLE catatan_terjadwal ADD COLUMN loop_end_date TEXT');
          await db.execute('ALTER TABLE catatan_terjadwal ADD COLUMN parent_id INTEGER');
          // print('Berhasil menambahkan kolom looping ke tabel catatan_terjadwal');
        } else {
          // print('Kolom looping sudah ada di tabel catatan_terjadwal');
        }
      } catch (e) {
        // print('Error saat menambahkan kolom looping: $e');
      }
    }
    
    if (oldVersion < 11) {
      // print('Upgrading to version 11: Adding kategori to bimbingan_skripsi and creating kriteria_penilaian tables');
      
      // Tambahkan kolom kategori ke tabel bimbingan_skripsi
      try {
        final result = await db.rawQuery('PRAGMA table_info(bimbingan_skripsi)');
        bool hasKategoriColumn = false;
        
        for (var column in result) {
          if (column['name'] == 'kategori') {
            hasKategoriColumn = true;
            break;
          }
        }
        
        if (!hasKategoriColumn) {
          await db.execute('ALTER TABLE bimbingan_skripsi ADD COLUMN kategori TEXT DEFAULT "Bimbingan"');
          // print('Berhasil menambahkan kolom kategori ke tabel bimbingan_skripsi');
        } else {
          // print('Kolom kategori sudah ada di tabel bimbingan_skripsi');
        }
      } catch (e) {
        // print('Error saat menambahkan kolom kategori: $e');
      }
      
      // Buat tabel kriteria_penilaian jika belum ada
      try {
        final kriteriaTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='kriteria_penilaian'");
        if (kriteriaTables.isEmpty) {
          await db.execute('''
            CREATE TABLE kriteria_penilaian (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nama TEXT NOT NULL,
              deskripsi TEXT,
              bobot REAL NOT NULL DEFAULT 0.0,
              created_at TEXT DEFAULT CURRENT_TIMESTAMP
            )
          ''');
          // print('Berhasil membuat tabel kriteria_penilaian');
          
          // Insert default kriteria penilaian
          await db.insert('kriteria_penilaian', {
            'nama': 'Penguasaan Materi',
            'deskripsi': 'Kemampuan mahasiswa dalam menguasai materi skripsi',
            'bobot': 30.0,
          });
          
          await db.insert('kriteria_penilaian', {
            'nama': 'Metodologi Penelitian',
            'deskripsi': 'Ketepatan metodologi yang digunakan dalam penelitian',
            'bobot': 25.0,
          });
          
          await db.insert('kriteria_penilaian', {
            'nama': 'Analisis dan Pembahasan',
            'deskripsi': 'Kualitas analisis dan pembahasan hasil penelitian',
            'bobot': 25.0,
          });
          
          await db.insert('kriteria_penilaian', {
            'nama': 'Presentasi dan Komunikasi',
            'deskripsi': 'Kemampuan presentasi dan komunikasi saat ujian',
            'bobot': 20.0,
          });
          
          // print('Berhasil menambahkan kriteria penilaian default');
        }
      } catch (e) {
        // print('Error saat membuat tabel kriteria_penilaian: $e');
      }
      
      // Buat tabel penilaian_penguji jika belum ada
      try {
        final penilaianTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='penilaian_penguji'");
        if (penilaianTables.isEmpty) {
          await db.execute('''
            CREATE TABLE penilaian_penguji (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              bimbingan_skripsi_id INTEGER NOT NULL,
              kriteria_penilaian_id INTEGER NOT NULL,
              nilai REAL NOT NULL DEFAULT 0.0,
              catatan TEXT,
              tahapan TEXT DEFAULT 'Seminar',
              created_at TEXT DEFAULT CURRENT_TIMESTAMP,
              FOREIGN KEY (bimbingan_skripsi_id) REFERENCES bimbingan_skripsi (id),
              FOREIGN KEY (kriteria_penilaian_id) REFERENCES kriteria_penilaian (id)
            )
          ''');
          // print('Berhasil membuat tabel penilaian_penguji');
        } else {
          // Tambahkan kolom tahapan jika belum ada
          try {
            await db.execute('ALTER TABLE penilaian_penguji ADD COLUMN tahapan TEXT DEFAULT "Seminar"');
            // print('Berhasil menambahkan kolom tahapan ke tabel penilaian_penguji');
          } catch (e) {
            // print('Kolom tahapan mungkin sudah ada: $e');
          }
        }
      } catch (e) {
        // print('Error saat membuat tabel penilaian_penguji: $e');
      }
    }
    
    if (oldVersion < 12) {
      // print('Upgrading to version 12: Fixing nilai_tugas foreign key constraint');
      
      // Perbaiki foreign key constraint pada tabel nilai_tugas
      try {
        // Backup data dari tabel nilai_tugas jika ada
        final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='nilai_tugas'");
        
        if (tables.isNotEmpty) {
          final backupData = await db.query('nilai_tugas');
          
          // Hapus tabel lama
          await db.execute('DROP TABLE IF EXISTS nilai_tugas');
          
          // Buat tabel baru dengan foreign key constraint yang benar
          await db.execute('''
            CREATE TABLE nilai_tugas (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              kelas_id INTEGER,
              tugas_id INTEGER,
              mahasiswa_id INTEGER,
              nilai REAL,
              keterangan TEXT,
              FOREIGN KEY (kelas_id) REFERENCES kelas (id),
              FOREIGN KEY (tugas_id) REFERENCES tugas_kelas (id),
              FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id),
              UNIQUE(kelas_id, tugas_id, mahasiswa_id)
            )
          ''');
          
          // Restore data yang valid (hanya yang memiliki tugas_id yang ada di tugas_kelas)
          for (final row in backupData) {
            try {
              // Cek apakah tugas_id ada di tabel tugas_kelas
              final tugasExists = await db.query(
                'tugas_kelas',
                where: 'id = ?',
                whereArgs: [row['tugas_id']],
              );
              
              if (tugasExists.isNotEmpty) {
                await db.insert('nilai_tugas', row);
              }
            } catch (e) {
              // Skip data yang tidak valid
              // print('Skipping invalid nilai_tugas data: $e');
            }
          }
          
          // print('nilai_tugas foreign key constraint fixed successfully');
        }
      } catch (e) {
        // print('Error fixing nilai_tugas foreign key: $e');
      }
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tabel Bobot Penilaian
    await db.execute('''
      CREATE TABLE bobot_penilaian (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER UNIQUE,
        bobot_tugas REAL DEFAULT 5.0,
        bobot_uts REAL DEFAULT 15.0,
        bobot_uas REAL DEFAULT 20.0,
        bobot_presensi REAL DEFAULT 10.0,
        bobot_proses_kerja REAL DEFAULT 20.0,
        bobot_hasil_kerja REAL DEFAULT 30.0,
        FOREIGN KEY (kelas_id) REFERENCES kelas (id)
      )
    ''');
    // Tabel Prodi
    await db.execute('''
      CREATE TABLE prodi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kode TEXT,
        jenjang TEXT DEFAULT 'S1',
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Tabel Angkatan
    await db.execute('''
      CREATE TABLE angkatan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        prodi_id INTEGER,
        tahun INTEGER NOT NULL,
        jumlah_mahasiswa INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (prodi_id) REFERENCES prodi (id)
      )
    ''');

    // Tabel Semester
    await db.execute('''
      CREATE TABLE semester (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        tahun_akademik TEXT NOT NULL,
        tanggal_mulai TEXT,
        tanggal_selesai TEXT,
        is_active INTEGER DEFAULT 1,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Tabel Mata Kuliah
    await db.execute('''
      CREATE TABLE mata_kuliah (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        semester_id INTEGER,
        prodi_id INTEGER,
        angkatan_id INTEGER,
        nama TEXT NOT NULL,
        kode TEXT,
        sks INTEGER,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (semester_id) REFERENCES semester (id),
        FOREIGN KEY (prodi_id) REFERENCES prodi (id),
        FOREIGN KEY (angkatan_id) REFERENCES angkatan (id)
      )
    ''');

    // Tabel Mahasiswa - Updated with additional fields
    await db.execute('''
      CREATE TABLE mahasiswa (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nim TEXT UNIQUE NOT NULL,
        nama TEXT NOT NULL,
        prodi_id INTEGER,
        angkatan_id INTEGER,
        email TEXT,
        no_hp TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (prodi_id) REFERENCES prodi (id),
        FOREIGN KEY (angkatan_id) REFERENCES angkatan (id)
      )
    ''');

    // Tabel Pertemuan - Updated without tugas fields
    await db.execute('''
      CREATE TABLE pertemuan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mata_kuliah_id INTEGER,
        pertemuan_ke INTEGER,
        tanggal TEXT,
        materi TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (mata_kuliah_id) REFERENCES mata_kuliah (id)
      )
    ''');

    // Tabel Tugas - New table for assignments
    await db.execute('''
      CREATE TABLE tugas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mata_kuliah_id INTEGER,
        pertemuan_id INTEGER,
        judul TEXT NOT NULL,
        deskripsi TEXT,
        deadline TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (mata_kuliah_id) REFERENCES mata_kuliah (id),
        FOREIGN KEY (pertemuan_id) REFERENCES pertemuan (id)
      )
    ''');

    // Tabel Kehadiran
    await db.execute('''
      CREATE TABLE kehadiran (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pertemuan_id INTEGER,
        mahasiswa_id INTEGER,
        hadir INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (pertemuan_id) REFERENCES pertemuan (id),
        FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id)
      )
    ''');

    // Tabel Nilai
    await db.execute('''
      CREATE TABLE nilai (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mata_kuliah_id INTEGER,
        mahasiswa_id INTEGER,
        tugas REAL DEFAULT 0,
        uts REAL DEFAULT 0,
        uas REAL DEFAULT 0,
        presensi REAL DEFAULT 0,
        nilai_akhir REAL DEFAULT 0,
        grade TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (mata_kuliah_id) REFERENCES mata_kuliah (id),
        FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id)
      )
    ''');

    // Tabel Mata Kuliah Mahasiswa (untuk enrollment)
    await db.execute('''
      CREATE TABLE mata_kuliah_mahasiswa (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mata_kuliah_id INTEGER,
        mahasiswa_id INTEGER,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (mata_kuliah_id) REFERENCES mata_kuliah (id),
        FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id),
        UNIQUE(mata_kuliah_id, mahasiswa_id)
      )
    ''');

    // Tambahkan tabel kelas dan kelas_mahasiswa di method _onCreate setelah tabel mata_kuliah_mahasiswa
    await db.execute('''
      CREATE TABLE kelas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mata_kuliah_id INTEGER,
        nama TEXT NOT NULL,
        deskripsi TEXT,
        kapasitas INTEGER,
        jam_mulai TEXT,
        jam_selesai TEXT,
        hari TEXT,
        ruang TEXT,
        foto_path TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (mata_kuliah_id) REFERENCES mata_kuliah (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE kelas_mahasiswa (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER,
        mahasiswa_id INTEGER,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (kelas_id) REFERENCES kelas (id),
        FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id),
        UNIQUE(kelas_id, mahasiswa_id)
      )
    ''');

    // Tabel Kehadiran Kelas - untuk presensi per kelas
    await db.execute('''
      CREATE TABLE kehadiran_kelas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER,
        pertemuan_id INTEGER,
        mahasiswa_id INTEGER,
        hadir INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (kelas_id) REFERENCES kelas (id),
        FOREIGN KEY (pertemuan_id) REFERENCES pertemuan (id),
        FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id)
      )
    ''');

    // Update tabel tugas untuk menambah kelas_id
    await db.execute('''
      CREATE TABLE tugas_kelas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER,
        pertemuan_id INTEGER,
        judul TEXT NOT NULL,
        deskripsi TEXT,
        deadline TEXT,
        file_pdf TEXT,
        kategori TEXT DEFAULT 'Tugas Biasa',
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (kelas_id) REFERENCES kelas (id),
        FOREIGN KEY (pertemuan_id) REFERENCES pertemuan (id)
      )
    ''');

    // Update tabel nilai untuk menambah kelas_id
    await db.execute('''
      CREATE TABLE nilai_kelas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER,
        mahasiswa_id INTEGER,
        tugas REAL DEFAULT 0,
        uts REAL DEFAULT 0,
        uas REAL DEFAULT 0,
        presensi REAL DEFAULT 0,
        nilai_akhir REAL DEFAULT 0,
        grade TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (kelas_id) REFERENCES kelas (id),
        FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id)
      )
    ''');

    // Tabel Bimbingan Skripsi - Updated with progress tracking
    await db.execute('''
      CREATE TABLE bimbingan_skripsi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mahasiswa_id INTEGER,
        judul_skripsi TEXT,
        status TEXT DEFAULT 'Aktif',
        target_pertemuan INTEGER DEFAULT 8,
        jumlah_pertemuan INTEGER DEFAULT 0,
        progress_persen INTEGER DEFAULT 0,
        tahapan TEXT DEFAULT 'Proposal',
        kategori TEXT DEFAULT 'Bimbingan',
        last_bimbingan_date TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id)
      )
    ''');

    // Tabel Log Bimbingan
    await db.execute('''
      CREATE TABLE log_bimbingan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bimbingan_skripsi_id INTEGER,
        tanggal TEXT,
        catatan TEXT,
        dokumen_path TEXT,
        foto_path TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (bimbingan_skripsi_id) REFERENCES bimbingan_skripsi (id)
      )
    ''');

    // Tabel Log Penyusunan Skripsi
    await db.execute('''
      CREATE TABLE log_penyusunan_skripsi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bimbingan_skripsi_id INTEGER,
        tanggal TEXT,
        bab TEXT,
        progress INTEGER DEFAULT 0,
        catatan TEXT,
        file_path TEXT,
        status TEXT DEFAULT 'Pending',
        revisi TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (bimbingan_skripsi_id) REFERENCES bimbingan_skripsi (id)
      )
    ''');

    // Tabel Penelitian
    await db.execute('''
      CREATE TABLE penelitian (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        judul TEXT NOT NULL,
        deskripsi TEXT,
        target TEXT,
        progress INTEGER DEFAULT 0,
        status TEXT DEFAULT 'Aktif',
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Tabel Progress Penelitian
    await db.execute('''
      CREATE TABLE progress_penelitian (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        penelitian_id INTEGER,
        tahapan TEXT,
        catatan TEXT,
        tanggal TEXT,
        selesai INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (penelitian_id) REFERENCES penelitian (id)
      )
    ''');

    // Tabel Catatan Pribadi
    await db.execute('''
      CREATE TABLE catatan_pribadi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        judul TEXT,
        isi TEXT,
        label TEXT,
        deadline TEXT,
        selesai INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    // Tabel Catatan Penelitian
    await db.execute('''
      CREATE TABLE catatan_penelitian (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        penelitian_id INTEGER,
        catatan TEXT,
        tanggal TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (penelitian_id) REFERENCES penelitian (id)
      )
    ''');
    
    // Tabel Dokumen Penelitian
    await db.execute('''
      CREATE TABLE dokumen_penelitian (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        penelitian_id INTEGER,
        nama TEXT,
        file_path TEXT,
        deskripsi TEXT,
        tanggal_upload TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (penelitian_id) REFERENCES penelitian (id)
      )
    ''');
    
    // Tabel Dokumentasi Kelas
    await db.execute('''
      CREATE TABLE dokumentasi_kelas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER NOT NULL,
        pertemuan_id INTEGER NOT NULL,
        judul TEXT NOT NULL,
        deskripsi TEXT,
        foto_path TEXT,
        tanggal_dibuat TEXT NOT NULL,
        tanggal_diperbarui TEXT,
        FOREIGN KEY (kelas_id) REFERENCES kelas (id),
        FOREIGN KEY (pertemuan_id) REFERENCES pertemuan (id)
      )
    ''');
    
    // Tabel Jadwal Kelas - untuk mendukung multiple jadwal per kelas
    await db.execute('''
      CREATE TABLE jadwal_kelas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER NOT NULL,
        hari TEXT NOT NULL,
        jam_mulai TEXT NOT NULL,
        jam_selesai TEXT NOT NULL,
        ruang TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (kelas_id) REFERENCES kelas (id)
      )
    ''');
    
    // Tabel Catatan Terjadwal - untuk catatan dengan pengingat
    await db.execute('''
      CREATE TABLE catatan_terjadwal (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        judul TEXT NOT NULL,
        isi TEXT NOT NULL,
        kategori TEXT NOT NULL,
        tanggal TEXT,
        waktu_pengingat TEXT,
        is_selesai INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT,
        is_looping INTEGER DEFAULT 0,
        loop_type TEXT,
        loop_days TEXT,
        loop_end_date TEXT,
        parent_id INTEGER
      )
    ''');
    
    // Tabel Kriteria Penilaian - untuk penilaian penguji
    await db.execute('''
      CREATE TABLE kriteria_penilaian (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        deskripsi TEXT,
        bobot REAL NOT NULL DEFAULT 0.0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    // Tabel Penilaian Penguji - untuk menyimpan nilai per kriteria
    await db.execute('''
      CREATE TABLE penilaian_penguji (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bimbingan_skripsi_id INTEGER NOT NULL,
        kriteria_penilaian_id INTEGER NOT NULL,
        nilai REAL NOT NULL DEFAULT 0.0,
        catatan TEXT,
        tahapan TEXT DEFAULT 'Seminar',
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (bimbingan_skripsi_id) REFERENCES bimbingan_skripsi (id),
        FOREIGN KEY (kriteria_penilaian_id) REFERENCES kriteria_penilaian (id)
      )
    ''');

    // Insert data default
    await _insertDefaultData(db);
  }

  Future<void> _insertDefaultData(Database db) async {
    // Insert semester default
    await db.insert('semester', {
      'nama': 'Ganjil',
      'tahun_akademik': '2024/2025',
      'tanggal_mulai': '2024-08-01',
      'tanggal_selesai': '2024-12-31',
      'is_active': 1
    });

    // Insert prodi default
    final prodiId = await db.insert('prodi', {
      'nama': 'D3 Teknik Sipil',
      'kode': 'TS',
      'jenjang': 'D3'
    });

    await db.insert('prodi', {
      'nama': 'D4 Perancangan Jalan dan Jembatan',
      'kode': 'PJJ',
      'jenjang': 'D4'
    });

    await db.insert('prodi', {
      'nama': 'D4 Teknik Perencanaan dan Irigasi Pantai',
      'kode': 'TPIPP',
      'jenjang': 'D4'
    });

    // Insert angkatan default
    final angkatanId = await db.insert('angkatan', {
      'prodi_id': prodiId,
      'tahun': 2024,
      'jumlah_mahasiswa': 0
    });

    await db.insert('angkatan', {
      'prodi_id': prodiId,
      'tahun': 2023,
      'jumlah_mahasiswa': 0
    });

    // Insert sample mahasiswa
    await db.insert('mahasiswa', {
      'nim': '2024001',
      'nama': 'Ahmad Rizki',
      'prodi_id': prodiId,
      'angkatan_id': angkatanId,
      'email': 'ahmad.rizki@email.com',
      'no_hp': '081234567890'
    });

    await db.insert('mahasiswa', {
      'nim': '2024002',
      'nama': 'Siti Nurhaliza',
      'prodi_id': prodiId,
      'angkatan_id': angkatanId,
      'email': 'siti.nurhaliza@email.com',
      'no_hp': '081234567891'
    });
    
    // Insert default kriteria penilaian
    await db.insert('kriteria_penilaian', {
      'nama': 'Penguasaan Materi',
      'deskripsi': 'Kemampuan mahasiswa dalam menguasai materi skripsi',
      'bobot': 30.0,
    });
    
    await db.insert('kriteria_penilaian', {
      'nama': 'Metodologi Penelitian',
      'deskripsi': 'Ketepatan metodologi yang digunakan dalam penelitian',
      'bobot': 25.0,
    });
    
    await db.insert('kriteria_penilaian', {
      'nama': 'Analisis dan Pembahasan',
      'deskripsi': 'Kualitas analisis dan pembahasan hasil penelitian',
      'bobot': 25.0,
    });
    
    await db.insert('kriteria_penilaian', {
      'nama': 'Presentasi dan Komunikasi',
      'deskripsi': 'Kemampuan presentasi dan komunikasi saat ujian',
      'bobot': 20.0,
    });
  }

  Future<List<Map<String, dynamic>>> getBimbinganWithReminders() async {
    final db = await instance.database;
    final now = DateTime.now();
    final fourteenDaysAgo = now.subtract(const Duration(days: 14));

    return db.rawQuery('''
      SELECT bs.*, m.nama as nama_mahasiswa, m.nim, p.nama as prodi_nama, 
             a.tahun as angkatan_tahun, m.prodi_id, m.angkatan_id,
             CASE 
               WHEN bs.last_bimbingan_date IS NULL THEN 1
               WHEN date(bs.last_bimbingan_date) < date(?) THEN 1
               ELSE 0
             END as needs_reminder
      FROM bimbingan_skripsi bs
      JOIN mahasiswa m ON bs.mahasiswa_id = m.id
      LEFT JOIN prodi p ON m.prodi_id = p.id
      LEFT JOIN angkatan a ON m.angkatan_id = a.id
      ORDER BY needs_reminder DESC, bs.last_bimbingan_date DESC NULLS LAST
    ''', [fourteenDaysAgo.toIso8601String()]);
  }

  Future<void> updateLastBimbinganDate(int bimbinganId, String date) async {
    final db = await instance.database;
    await db.update(
      'bimbingan_skripsi',
      {'last_bimbingan_date': date},
      where: 'id = ?',
      whereArgs: [bimbinganId],
    );
  }

  Future<void> updateBimbingan(int bimbinganId, Map<String, dynamic> data) async {
    final db = await instance.database;
    await db.update(
      'bimbingan_skripsi',
      data,
      where: 'id = ?',
      whereArgs: [bimbinganId],
    );
  }

  Future<List<Map<String, dynamic>>> getLogBimbinganWithDocs(int bimbinganId) async {
    final db = await instance.database;
    return db.query(
      'log_bimbingan',
      where: 'bimbingan_skripsi_id = ?',
      whereArgs: [bimbinganId],
      orderBy: 'tanggal DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getLogPenyusunanSkripsi(int bimbinganId) async {
    final db = await instance.database;
    return db.query(
      'log_penyusunan_skripsi',
      where: 'bimbingan_skripsi_id = ?',
      whereArgs: [bimbinganId],
      orderBy: 'tanggal DESC',
    );
  }

  Future<int> addLogPenyusunan({
    required int bimbinganId,
    required String tanggal,
    required String bab,
    required int progress,
    required String catatan,
    String? filePath,
    String status = 'Pending',
    String? revisi,
  }) async {
    final db = await instance.database;
    return await db.insert('log_penyusunan_skripsi', {
      'bimbingan_skripsi_id': bimbinganId,
      'tanggal': tanggal,
      'bab': bab,
      'progress': progress,
      'catatan': catatan,
      'file_path': filePath,
      'status': status,
      'revisi': revisi,
    });
  }

  Future<void> updateLogPenyusunanStatus({
    required int logId,
    required String status,
    String? revisi,
  }) async {
    final db = await instance.database;
    await db.update(
      'log_penyusunan_skripsi',
      {
        'status': status,
        'revisi': revisi,
      },
      where: 'id = ?',
      whereArgs: [logId],
    );
  }
  
  // Fungsi untuk Penelitian
  Future<List<Map<String, dynamic>>> getAllPenelitian() async {
    final db = await instance.database;
    return await db.query('penelitian', orderBy: 'created_at DESC');
  }
  
  Future<Map<String, dynamic>?> getPenelitianById(int id) async {
    final db = await instance.database;
    final results = await db.query(
      'penelitian',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }
  
  Future<int> insertPenelitian(Map<String, dynamic> penelitian) async {
    final db = await instance.database;
    return await db.insert('penelitian', penelitian);
  }
  
  Future<int> updatePenelitian(Map<String, dynamic> penelitian) async {
    final db = await instance.database;
    return await db.update(
      'penelitian',
      penelitian,
      where: 'id = ?',
      whereArgs: [penelitian['id']],
    );
  }
  
  Future<int> deletePenelitian(int id) async {
    final db = await instance.database;
    // Hapus semua data terkait terlebih dahulu
    await db.delete('progress_penelitian', where: 'penelitian_id = ?', whereArgs: [id]);
    await db.delete('catatan_penelitian', where: 'penelitian_id = ?', whereArgs: [id]);
    await db.delete('dokumen_penelitian', where: 'penelitian_id = ?', whereArgs: [id]);
    // Hapus penelitian
    return await db.delete('penelitian', where: 'id = ?', whereArgs: [id]);
  }
  
  // Fungsi untuk Tahap Penelitian
  Future<List<Map<String, dynamic>>> getTahapPenelitian(int penelitianId) async {
    final db = await instance.database;
    return await db.query(
      'progress_penelitian',
      where: 'penelitian_id = ?',
      whereArgs: [penelitianId],
      orderBy: 'id ASC',
    );
  }
  
  Future<int> insertTahapPenelitian(Map<String, dynamic> tahap) async {
    final db = await instance.database;
    final id = await db.insert('progress_penelitian', tahap);
    await updatePenelitianProgress(tahap['penelitian_id']);
    return id;
  }
  
  Future<int> updateTahapPenelitian(Map<String, dynamic> tahap) async {
    final db = await instance.database;
    final result = await db.update(
      'progress_penelitian',
      tahap,
      where: 'id = ?',
      whereArgs: [tahap['id']],
    );
    await updatePenelitianProgress(tahap['penelitian_id']);
    return result;
  }
  
  Future<int> deleteTahapPenelitian(int id, int penelitianId) async {
    final db = await instance.database;
    final result = await db.delete('progress_penelitian', where: 'id = ?', whereArgs: [id]);
    await updatePenelitianProgress(penelitianId);
    return result;
  }
  
  Future<void> updatePenelitianProgress(int penelitianId) async {
    final db = await instance.database;
    
    // Hitung total tahapan dan tahapan yang selesai
    final result = await db.rawQuery('''
      SELECT 
        COUNT(*) as total,
        SUM(CASE WHEN selesai = 1 THEN 1 ELSE 0 END) as completed
      FROM progress_penelitian
      WHERE penelitian_id = ?
    ''', [penelitianId]);
    
    final total = result.first['total'] as int;
    final completed = result.first['completed'] as int;
    
    // Hitung persentase progress
    int progressPercent = 0;
    if (total > 0) {
      progressPercent = ((completed / total) * 100).round();
    }
    
    // Update progress penelitian
    await db.update(
      'penelitian',
      {'progress': progressPercent},
      where: 'id = ?',
      whereArgs: [penelitianId],
    );
  }
  
  // Fungsi untuk Catatan Penelitian
  Future<List<Map<String, dynamic>>> getCatatanPenelitian(int penelitianId) async {
    final db = await instance.database;
    return await db.query(
      'catatan_penelitian',
      where: 'penelitian_id = ?',
      whereArgs: [penelitianId],
      orderBy: 'tanggal DESC',
    );
  }
  
  Future<int> insertCatatanPenelitian(Map<String, dynamic> catatan) async {
    final db = await instance.database;
    return await db.insert('catatan_penelitian', catatan);
  }
  
  Future<int> updateCatatanPenelitian(Map<String, dynamic> catatan) async {
    final db = await instance.database;
    return await db.update(
      'catatan_penelitian',
      catatan,
      where: 'id = ?',
      whereArgs: [catatan['id']],
    );
  }
  
  Future<int> deleteCatatanPenelitian(int id) async {
    final db = await instance.database;
    return await db.delete('catatan_penelitian', where: 'id = ?', whereArgs: [id]);
  }
  
  // Fungsi untuk Dokumen Penelitian
  Future<List<Map<String, dynamic>>> getDokumenPenelitian(int penelitianId) async {
    final db = await instance.database;
    return await db.query(
      'dokumen_penelitian',
      where: 'penelitian_id = ?',
      whereArgs: [penelitianId],
      orderBy: 'tanggal_upload DESC',
    );
  }
  
  Future<int> insertDokumenPenelitian(Map<String, dynamic> dokumen) async {
    final db = await instance.database;
    return await db.insert('dokumen_penelitian', dokumen);
  }
  
  Future<int> updateDokumenPenelitian(Map<String, dynamic> dokumen) async {
    final db = await instance.database;
    return await db.update(
      'dokumen_penelitian',
      dokumen,
      where: 'id = ?',
      whereArgs: [dokumen['id']],
    );
  }
  
  Future<int> deleteDokumenPenelitian(int id) async {
    final db = await instance.database;
    return await db.delete('dokumen_penelitian', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getSkripsiProgress(int bimbinganId) async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT AVG(progress) as avg_progress
      FROM log_penyusunan_skripsi
      WHERE bimbingan_skripsi_id = ? AND status = 'Disetujui'
    ''', [bimbinganId]);
    
    return (result.first['avg_progress'] as num?)?.toDouble() ?? 0.0;
  }

  Future<List<Map<String, dynamic>>> getPertemuanByMataKuliah(int mataKuliahId) async {
    final db = await instance.database;
    return db.query(
      'pertemuan',
      where: 'mata_kuliah_id = ?',
      whereArgs: [mataKuliahId],
      orderBy: 'pertemuan_ke',
    );
  }

  Future<List<Map<String, dynamic>>> getPertemuanByKelas(int kelasId) async {
    final db = await instance.database;
    return db.rawQuery('''
      SELECT p.*
      FROM pertemuan p
      JOIN kelas k ON p.mata_kuliah_id = k.mata_kuliah_id
      WHERE k.id = ?
      ORDER BY p.pertemuan_ke
    ''', [kelasId]);
  }

  Future<int> insertPertemuan(Map<String, dynamic> pertemuan) async {
    final db = await instance.database;
    return await db.insert('pertemuan', pertemuan);
  }

  // Tugas methods
  Future<List<Map<String, dynamic>>> getTugasByMataKuliah(int mataKuliahId, {int? pertemuanId}) async {
    final db = await instance.database;
    String whereClause = 'k.mata_kuliah_id = ?';
    List<dynamic> whereArgs = [mataKuliahId];
    
    if (pertemuanId != null) {
      whereClause += ' AND tk.pertemuan_id = ?';
      whereArgs.add(pertemuanId);
    }
    
    return db.rawQuery('''
      SELECT tk.*, p.pertemuan_ke, p.tanggal as tanggal_pertemuan, k.nama as nama_kelas
      FROM tugas_kelas tk
      LEFT JOIN pertemuan p ON tk.pertemuan_id = p.id
      LEFT JOIN kelas k ON tk.kelas_id = k.id
      WHERE $whereClause
      ORDER BY tk.deadline ASC, p.pertemuan_ke ASC
    ''', whereArgs);
  }

  Future<List<Map<String, dynamic>>> getTugasByKelas(int kelasId, {int? pertemuanId, String? kategori}) async {
    final db = await instance.database;
    String whereClause = 'tk.kelas_id = ?';
    List<dynamic> whereArgs = [kelasId];
    
    if (pertemuanId != null) {
      whereClause += ' AND tk.pertemuan_id = ?';
      whereArgs.add(pertemuanId);
    }
    
    if (kategori != null) {
      whereClause += ' AND tk.kategori = ?';
      whereArgs.add(kategori);
    }
    
    return db.rawQuery('''
      SELECT tk.*, p.pertemuan_ke, p.tanggal as tanggal_pertemuan, k.nama as nama_kelas
      FROM tugas_kelas tk
      LEFT JOIN pertemuan p ON tk.pertemuan_id = p.id
      LEFT JOIN kelas k ON tk.kelas_id = k.id
      WHERE $whereClause
      ORDER BY tk.deadline ASC, p.pertemuan_ke ASC
    ''', whereArgs);
  }

  Future<int> insertTugas(Map<String, dynamic> tugas) async {
    // Pastikan kolom file_pdf ada sebelum insert
    await ensureFilePdfColumn();
    
    final db = await instance.database;
    return await db.insert('tugas_kelas', tugas);
  }

  Future<void> updateTugas(int id, Map<String, dynamic> tugas) async {
    // Pastikan kolom file_pdf ada sebelum update
    await ensureFilePdfColumn();
    
    final db = await instance.database;
    await db.update('tugas_kelas', tugas, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteTugas(int id) async {
    final db = await instance.database;
    await db.delete('tugas_kelas', where: 'id = ?', whereArgs: [id]);
  }

  // Presensi methods
  Future<List<Map<String, dynamic>>> getPresensiByMataKuliah(int mataKuliahId, {int? pertemuanId}) async {
    final db = await instance.database;
    String whereClause = 'p.mata_kuliah_id = ?';
    List<dynamic> whereArgs = [mataKuliahId];
    
    if (pertemuanId != null) {
      whereClause += ' AND p.id = ?';
      whereArgs.add(pertemuanId);
    }
    
    return db.rawQuery('''
      SELECT k.*, m.nama as nama_mahasiswa, m.nim, 
             p.pertemuan_ke, p.tanggal as tanggal_pertemuan, p.materi
      FROM kehadiran k
      JOIN mahasiswa m ON k.mahasiswa_id = m.id
      JOIN pertemuan p ON k.pertemuan_id = p.id
      WHERE $whereClause
      ORDER BY p.pertemuan_ke, m.nama
    ''', whereArgs);
  }

  Future<List<Map<String, dynamic>>> getMahasiswaForPresensi(int mataKuliahId, int pertemuanId) async {
    final db = await instance.database;
    return db.rawQuery('''
      SELECT m.*, 
             COALESCE(k.hadir, 0) as hadir,
             k.id as kehadiran_id
      FROM mahasiswa m
      JOIN mata_kuliah_mahasiswa mkm ON m.id = mkm.mahasiswa_id
      LEFT JOIN kehadiran k ON m.id = k.mahasiswa_id AND k.pertemuan_id = ?
      WHERE mkm.mata_kuliah_id = ?
      ORDER BY m.nama
    ''', [pertemuanId, mataKuliahId]);
  }

  Future<void> updatePresensi(int pertemuanId, int mahasiswaId, bool hadir) async {
    final db = await instance.database;
    
    // Check if record exists
    final existing = await db.query(
      'kehadiran',
      where: 'pertemuan_id = ? AND mahasiswa_id = ?',
      whereArgs: [pertemuanId, mahasiswaId],
    );
    
    if (existing.isNotEmpty) {
      // Update existing record
      await db.update(
        'kehadiran',
        {'hadir': hadir ? 1 : 0},
        where: 'pertemuan_id = ? AND mahasiswa_id = ?',
        whereArgs: [pertemuanId, mahasiswaId],
      );
    } else {
      // Insert new record
      await db.insert('kehadiran', {
        'pertemuan_id': pertemuanId,
        'mahasiswa_id': mahasiswaId,
        'hadir': hadir ? 1 : 0,
      });
    }
  }

  Future<Map<String, dynamic>> getPresensiStats(int mataKuliahId) async {
    final db = await instance.database;
    
    final totalPertemuan = await db.rawQuery('''
      SELECT COUNT(*) as count FROM pertemuan WHERE mata_kuliah_id = ?
    ''', [mataKuliahId]);
    
    final totalMahasiswa = await db.rawQuery('''
      SELECT COUNT(*) as count FROM mata_kuliah_mahasiswa WHERE mata_kuliah_id = ?
    ''', [mataKuliahId]);
    
    final totalKehadiran = await db.rawQuery('''
      SELECT COUNT(*) as count FROM kehadiran k
      JOIN pertemuan p ON k.pertemuan_id = p.id
      WHERE p.mata_kuliah_id = ? AND k.hadir = 1
    ''', [mataKuliahId]);
    
    return {
      'total_pertemuan': totalPertemuan.first['count'] as int,
      'total_mahasiswa': totalMahasiswa.first['count'] as int,
      'total_kehadiran': totalKehadiran.first['count'] as int,
    };
  }

  // Tambahkan method-method untuk mengelola kelas
  Future<List<Map<String, dynamic>>> getKelasByMataKuliah(int mataKuliahId) async {
    final db = await instance.database;
    return db.rawQuery('''
      SELECT k.*, mk.nama as nama_mata_kuliah,
             (SELECT COUNT(*) FROM kelas_mahasiswa WHERE kelas_id = k.id) as jumlah_mahasiswa
      FROM kelas k
      JOIN mata_kuliah mk ON k.mata_kuliah_id = mk.id
      WHERE k.mata_kuliah_id = ?
      ORDER BY k.nama
    ''', [mataKuliahId]);
  }

  Future<int> insertKelas(Map<String, dynamic> kelas) async {
    final db = await instance.database;
    return await db.insert('kelas', kelas);
  }

  Future<void> updateKelas(int id, Map<String, dynamic> kelas) async {
    final db = await instance.database;
    await db.update('kelas', kelas, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteKelas(int id) async {
    final db = await instance.database;
    // Hapus jadwal kelas terlebih dahulu
    await db.delete('jadwal_kelas', where: 'kelas_id = ?', whereArgs: [id]);
    // Kemudian hapus kelas
    await db.delete('kelas', where: 'id = ?', whereArgs: [id]);
  }

  // Method untuk mengelola jadwal kelas
  Future<int> insertJadwalKelas(Map<String, dynamic> jadwal) async {
    final db = await instance.database;
    return await db.insert('jadwal_kelas', jadwal);
  }

  Future<void> updateJadwalKelas(int id, Map<String, dynamic> jadwal) async {
    final db = await instance.database;
    await db.update('jadwal_kelas', jadwal, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteJadwalKelas(int id) async {
    final db = await instance.database;
    await db.delete('jadwal_kelas', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAllJadwalKelas(int kelasId) async {
    final db = await instance.database;
    await db.delete('jadwal_kelas', where: 'kelas_id = ?', whereArgs: [kelasId]);
  }

  Future<List<Map<String, dynamic>>> getJadwalKelas(int kelasId) async {
    final db = await instance.database;
    return await db.query(
      'jadwal_kelas',
      where: 'kelas_id = ?',
      whereArgs: [kelasId],
      orderBy: 'hari, jam_mulai',
    );
  }

  // Method untuk mengelola mahasiswa kelas
  Future<List<Map<String, dynamic>>> getMahasiswaByKelas(int kelasId) async {
    final db = await instance.database;
    return db.rawQuery('''
      SELECT m.*, p.nama as nama_prodi, a.tahun as tahun_angkatan
      FROM mahasiswa m
      JOIN kelas_mahasiswa km ON m.id = km.mahasiswa_id
      LEFT JOIN prodi p ON m.prodi_id = p.id
      LEFT JOIN angkatan a ON m.angkatan_id = a.id
      WHERE km.kelas_id = ?
      ORDER BY m.nama
    ''', [kelasId]);
  }

  // Method untuk mengambil informasi lengkap kelas dengan mata kuliah, semester, dan angkatan
  Future<Map<String, dynamic>?> getKelasDetailInfo(int kelasId) async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT 
        k.nama as nama_kelas,
        mk.nama as nama_mata_kuliah,
        mk.kode as kode_mata_kuliah,
        mk.sks,
        s.nama as nama_semester,
        p.nama as nama_prodi,
        a.tahun as tahun_angkatan
      FROM kelas k
      JOIN mata_kuliah mk ON k.mata_kuliah_id = mk.id
      LEFT JOIN semester s ON mk.semester_id = s.id
      LEFT JOIN prodi p ON mk.prodi_id = p.id
      LEFT JOIN angkatan a ON mk.angkatan_id = a.id
      WHERE k.id = ?
    ''', [kelasId]);
    
    return result.isNotEmpty ? result.first : null;
  }

  Future<List<Map<String, dynamic>>> getMahasiswaAvailableForKelas(int kelasId, int mataKuliahId) async {
    final db = await instance.database;
    return db.rawQuery('''
      SELECT m.*, p.nama as nama_prodi, a.tahun as tahun_angkatan
      FROM mahasiswa m
      JOIN mata_kuliah_mahasiswa mkm ON m.id = mkm.mahasiswa_id
      LEFT JOIN prodi p ON m.prodi_id = p.id
      LEFT JOIN angkatan a ON m.angkatan_id = a.id
      WHERE mkm.mata_kuliah_id = ? 
      AND m.id NOT IN (
        SELECT mahasiswa_id FROM kelas_mahasiswa WHERE kelas_id = ?
      )
      ORDER BY m.nama
    ''', [mataKuliahId, kelasId]);
  }

  Future<void> addMahasiswaToKelas(int kelasId, int mahasiswaId) async {
    final db = await instance.database;
    await db.insert('kelas_mahasiswa', {
      'kelas_id': kelasId,
      'mahasiswa_id': mahasiswaId,
    });
    
    // Ensure proses_kerja and hasil_kerja columns exist
    await ensureProsesHasilKerjaColumns();
    
    // Create initial nilai record
    await db.insert('nilai_kelas', {
      'kelas_id': kelasId,
      'mahasiswa_id': mahasiswaId,
      'tugas': 0,
      'uts': 0,
      'uas': 0,
      'presensi': 0,
      'proses_kerja': 0,
      'hasil_kerja': 0,
      'nilai_akhir': 0,
      'grade': 'E',
    });
  }

  Future<void> removeMahasiswaFromKelas(int kelasId, int mahasiswaId) async {
    final db = await instance.database;
    await db.delete(
      'kelas_mahasiswa',
      where: 'kelas_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, mahasiswaId],
    );
    
    // Delete nilai record
    await db.delete(
      'nilai_kelas',
      where: 'kelas_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, mahasiswaId],
    );
  }

  // Method untuk presensi kelas
  Future<List<Map<String, dynamic>>> getPresensiByKelas(int kelasId, {int? pertemuanId}) async {
    final db = await instance.database;
    String whereClause = 'k.kelas_id = ?';
    List<dynamic> whereArgs = [kelasId];
    
    if (pertemuanId != null) {
      whereClause += ' AND k.pertemuan_id = ?';
      whereArgs.add(pertemuanId);
    }
    
    return db.rawQuery('''
    SELECT k.*, m.nama as nama_mahasiswa, m.nim, 
           p.pertemuan_ke, p.tanggal as tanggal_pertemuan, p.materi
    FROM kehadiran_kelas k
    JOIN mahasiswa m ON k.mahasiswa_id = m.id
    JOIN pertemuan p ON k.pertemuan_id = p.id
    WHERE $whereClause
    ORDER BY p.pertemuan_ke, m.nama
  ''', whereArgs);
  }

  Future<List<Map<String, dynamic>>> getMahasiswaForPresensiKelas(int kelasId, int pertemuanId) async {
    final db = await instance.database;
    
    try {
      // Periksa apakah kolom status ada di tabel kehadiran_kelas
      final tableInfo = await db.rawQuery("PRAGMA table_info(kehadiran_kelas)");
      final hasStatusColumn = tableInfo.any((column) => column['name'] == 'status');
      
      List<Map<String, Object?>> result;
      
      if (hasStatusColumn) {
        // Jika kolom status ada, gunakan dalam query
        result = await db.rawQuery('''
          SELECT 
            m.*, 
            COALESCE(k.hadir, 0) as hadir,
            COALESCE(k.status, CASE WHEN COALESCE(k.hadir, 0) = 1 THEN 'hadir' ELSE 'alpha' END) as status,
            k.id as kehadiran_id
          FROM mahasiswa m
          JOIN kelas_mahasiswa km ON m.id = km.mahasiswa_id
          LEFT JOIN kehadiran_kelas k ON m.id = k.mahasiswa_id AND k.pertemuan_id = ? AND k.kelas_id = ?
          WHERE km.kelas_id = ?
          ORDER BY m.nama
        ''', [pertemuanId, kelasId, kelasId]);
      } else {
        // Jika kolom status tidak ada, gunakan query tanpa kolom status
        result = await db.rawQuery('''
          SELECT 
            m.*, 
            COALESCE(k.hadir, 0) as hadir,
            k.id as kehadiran_id
          FROM mahasiswa m
          JOIN kelas_mahasiswa km ON m.id = km.mahasiswa_id
          LEFT JOIN kehadiran_kelas k ON m.id = k.mahasiswa_id AND k.pertemuan_id = ? AND k.kelas_id = ?
          WHERE km.kelas_id = ?
          ORDER BY m.nama
        ''', [pertemuanId, kelasId, kelasId]);
      }
      
      // Buat salinan mutable dari setiap item untuk menghindari error read-only
      List<Map<String, dynamic>> mutableResult = [];
      
      for (var item in result) {
        final mutableItem = Map<String, dynamic>.from(item);
        
        // Tambahkan status jika belum ada berdasarkan nilai hadir
        if (!mutableItem.containsKey('status') || mutableItem['status'] == null) {
          final hadir = mutableItem['hadir'] as int? ?? 0;
          mutableItem['status'] = hadir == 1 ? 'hadir' : 'alpha';
        }
        
        mutableResult.add(mutableItem);
      }
      
      return mutableResult;
    } catch (e) {
      // print('Error in getMahasiswaForPresensiKelas: $e');
      
      // Fallback ke query sederhana jika terjadi error
      final result = await db.rawQuery('''
        SELECT 
          m.*, 
          COALESCE(k.hadir, 0) as hadir,
          k.id as kehadiran_id
        FROM mahasiswa m
        JOIN kelas_mahasiswa km ON m.id = km.mahasiswa_id
        LEFT JOIN kehadiran_kelas k ON m.id = k.mahasiswa_id AND k.pertemuan_id = ? AND k.kelas_id = ?
        WHERE km.kelas_id = ?
        ORDER BY m.nama
      ''', [pertemuanId, kelasId, kelasId]);
      
      // Ambil semua ID mahasiswa untuk query status secara terpisah
      final mahasiswaIds = result.map((item) => item['id'] as int).toList();
      
      // Periksa apakah kolom status ada di tabel kehadiran_kelas
      final tableInfo = await db.rawQuery("PRAGMA table_info(kehadiran_kelas)");
      final hasStatusColumn = tableInfo.any((column) => column['name'] == 'status');
      
      // Ambil status untuk semua mahasiswa dalam satu query jika kolom status ada
      List<Map<String, Object?>> statusList = [];
      if (mahasiswaIds.isNotEmpty && hasStatusColumn) {
        // Buat string placeholder untuk WHERE IN clause
        final placeholders = List.generate(mahasiswaIds.length, (i) => '?').join(',');
        
        statusList = await db.rawQuery('''
          SELECT mahasiswa_id, status
          FROM kehadiran_kelas
          WHERE kelas_id = ? AND pertemuan_id = ? AND mahasiswa_id IN ($placeholders)
        ''', [kelasId, pertemuanId, ...mahasiswaIds]);
      }
      
      // Konversi statusList ke Map untuk lookup yang lebih cepat
      final statusMap = <int, String>{};
      for (var item in statusList) {
        final mahasiswaId = item['mahasiswa_id'] as int;
        final status = item['status'] as String?;
        if (status != null) {
          statusMap[mahasiswaId] = status;
        }
      }
      
      // Buat salinan mutable dan tambahkan status
      List<Map<String, dynamic>> mutableResult = [];
      for (var item in result) {
        final mutableItem = Map<String, dynamic>.from(item);
        final mahasiswaId = item['id'] as int;
        final hadir = item['hadir'] as int? ?? 0;
        
        // Gunakan status dari statusMap jika ada, atau tentukan berdasarkan hadir
        mutableItem['status'] = statusMap[mahasiswaId] ?? (hadir == 1 ? 'hadir' : 'alpha');
        
        mutableResult.add(mutableItem);
      }
      
      return mutableResult;
    }
  }

  Future<void> updatePresensiKelas(int kelasId, int pertemuanId, int mahasiswaId, bool hadir) async {
    final db = await instance.database;
    
    // Check if record exists
    final existing = await db.query(
      'kehadiran_kelas',
      where: 'kelas_id = ? AND pertemuan_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, pertemuanId, mahasiswaId],
    );
    
    if (existing.isNotEmpty) {
      // Update existing record
      await db.update(
        'kehadiran_kelas',
        {
          'hadir': hadir ? 1 : 0,
          'status': hadir ? 'hadir' : 'alpha',
        },
        where: 'kelas_id = ? AND pertemuan_id = ? AND mahasiswa_id = ?',
        whereArgs: [kelasId, pertemuanId, mahasiswaId],
      );
    } else {
      // Insert new record
      await db.insert('kehadiran_kelas', {
        'kelas_id': kelasId,
        'pertemuan_id': pertemuanId,
        'mahasiswa_id': mahasiswaId,
        'hadir': hadir ? 1 : 0,
        'status': hadir ? 'hadir' : 'alpha',
      });
    }
  }
  
  // Metode baru untuk update status presensi dengan opsi lebih lengkap
  Future<void> updatePresensiStatusKelas(int kelasId, int pertemuanId, int mahasiswaId, String status) async {
    final db = await instance.database;
  
    // Validasi status
    final validStatus = ['hadir', 'izin', 'sakit', 'alpha'].contains(status) ? status : 'alpha';
    final isHadir = validStatus == 'hadir' ? 1 : 0;
  
    // Check if record exists
    final existing = await db.query(
      'kehadiran_kelas',
      where: 'kelas_id = ? AND pertemuan_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, pertemuanId, mahasiswaId],
    );
  
    try {
      // Pertama, pastikan kolom 'status' ada di tabel
      try {
        await db.execute("ALTER TABLE kehadiran_kelas ADD COLUMN status TEXT");
        // print("Berhasil menambahkan kolom status ke tabel kehadiran_kelas");
      } catch (alterError) {
        // Kolom sudah ada atau ada error lain, lanjutkan saja
      }
  
      // Sekarang kita yakin kolom status ada, update atau insert data
      if (existing.isNotEmpty) {
        // Update existing record
        await db.update(
          'kehadiran_kelas',
          {
            'hadir': isHadir,
            'status': validStatus,
          },
          where: 'kelas_id = ? AND pertemuan_id = ? AND mahasiswa_id = ?',
          whereArgs: [kelasId, pertemuanId, mahasiswaId],
        );
      } else {
        // Insert new record
        await db.insert('kehadiran_kelas', {
          'kelas_id': kelasId,
          'pertemuan_id': pertemuanId,
          'mahasiswa_id': mahasiswaId,
          'hadir': isHadir,
          'status': validStatus,
        });
      }
  
      // print("Berhasil update status presensi ke: $validStatus");
  
    } catch (e) {
      // print('Error in updatePresensiStatusKelas: $e');
      // Fallback ke update hadir saja tetapi tetap coba simpan status
      try {
        if (existing.isNotEmpty) {
          // Update existing record dengan status
          await db.update(
            'kehadiran_kelas',
            {
              'hadir': isHadir,
              'status': validStatus,
            },
            where: 'kelas_id = ? AND pertemuan_id = ? AND mahasiswa_id = ?',
            whereArgs: [kelasId, pertemuanId, mahasiswaId],
          );
        } else {
          // Insert new record dengan status
          await db.insert('kehadiran_kelas', {
            'kelas_id': kelasId,
            'pertemuan_id': pertemuanId,
            'mahasiswa_id': mahasiswaId,
            'hadir': isHadir,
            'status': validStatus,
          });
        }
  
        // print("Fallback: Berhasil update status presensi ke: $validStatus");
      } catch (innerError) {
        // print('Fallback error in updatePresensiStatusKelas: $innerError');
        // Jika masih gagal, coba tanpa status
        if (existing.isNotEmpty) {
          await db.update(
            'kehadiran_kelas',
            {'hadir': isHadir},
            where: 'kelas_id = ? AND pertemuan_id = ? AND mahasiswa_id = ?',
            whereArgs: [kelasId, pertemuanId, mahasiswaId],
          );
        } else {
          await db.insert('kehadiran_kelas', {
            'kelas_id': kelasId,
            'pertemuan_id': pertemuanId,
            'mahasiswa_id': mahasiswaId,
            'hadir': isHadir,
          });
        }
      }
    }
    
    // Update nilai presensi dan hitung ulang nilai akhir setelah mengubah kehadiran
    await _updatePresensiAndNilaiAkhir(kelasId, mahasiswaId);
  }

  // Helper method untuk update presensi dan nilai akhir
  Future<void> _updatePresensiAndNilaiAkhir(int kelasId, int mahasiswaId) async {
    final db = await instance.database;
    
    try {
      // Hitung persentase kehadiran berdasarkan data kehadiran_kelas
      final kehadiranResult = await db.rawQuery('''
        SELECT 
          COUNT(DISTINCT p.id) as total_pertemuan,
          COUNT(CASE WHEN kk.hadir = 1 THEN 1 END) as total_hadir
        FROM pertemuan p
        LEFT JOIN kehadiran_kelas kk ON kk.pertemuan_id = p.id 
          AND kk.kelas_id = ? AND kk.mahasiswa_id = ?
        WHERE p.mata_kuliah_id = (SELECT mata_kuliah_id FROM kelas WHERE id = ?)
      ''', [kelasId, mahasiswaId, kelasId]);
      
      if (kehadiranResult.isNotEmpty) {
        final totalPertemuan = kehadiranResult.first['total_pertemuan'] as int? ?? 0;
        final totalHadir = kehadiranResult.first['total_hadir'] as int? ?? 0;
        
        double presensiPersen = 0.0;
        if (totalPertemuan > 0) {
          presensiPersen = (totalHadir / totalPertemuan) * 100;
        }
        
        // Update nilai presensi di tabel nilai_kelas
        await db.rawUpdate('''
          UPDATE nilai_kelas 
          SET presensi = ?
          WHERE kelas_id = ? AND mahasiswa_id = ?
        ''', [presensiPersen, kelasId, mahasiswaId]);
        
        // Hitung ulang nilai akhir
        await _updateNilaiAkhir(kelasId, mahasiswaId);
      }
    } catch (e) {
      // print('Error updating presensi and nilai akhir: $e');
    }
  }

  // Method untuk tugas kelas - removed duplicate, using the one at line 1174

  Future<int> insertTugasKelas(Map<String, dynamic> tugas) async {
    final db = await instance.database;
    return await db.insert('tugas_kelas', tugas);
  }

  Future<void> updateTugasKelas(int id, Map<String, dynamic> tugas) async {
    final db = await instance.database;
    await db.update('tugas_kelas', tugas, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteTugasKelas(int id) async {
    final db = await instance.database;
    await db.delete('tugas_kelas', where: 'id = ?', whereArgs: [id]);
  }

  // Method untuk nilai kelas
  Future<List<Map<String, dynamic>>> getNilaiByKelas(int kelasId, {int? pertemuanId}) async {
    final db = await instance.database;
    
    // NOTE: The nilai_kelas table doesn't have a pertemuan_id column
    // so we can only filter by kelasId in the database query
    final result = await db.rawQuery('''
    SELECT n.*, m.nama as nama_mahasiswa, m.nim
    FROM nilai_kelas n
    JOIN mahasiswa m ON n.mahasiswa_id = m.id
    WHERE n.kelas_id = ?
    ORDER BY n.nilai_akhir DESC
  ''', [kelasId]);
  
    return result;
  }
  
  // Helper methods for updating nilai
  Future<void> _updateNilaiAkhir(int kelasId, int mahasiswaId) async {
    final db = await instance.database;
    
    // Pastikan kolom skala_penilaian ada sebelum melakukan operasi
    await ensureSkalaPenilaianColumn();
    
    // Get current nilai record
    final nilaiData = await db.query(
      'nilai_kelas',
      where: 'kelas_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, mahasiswaId],
    );
    
    // Get bobot penilaian untuk kelas ini
    final bobotData = await db.query(
      'bobot_penilaian',
      where: 'kelas_id = ?',
      whereArgs: [kelasId],
    );
    
    // Default bobot jika tidak ada konfigurasi khusus
    double bobotTugas = 5.0;
    double bobotUTS = 15.0;
    double bobotUAS = 20.0;
    double bobotPresensi = 10.0;
    double bobotProsesKerja = 20.0;
    double bobotHasilKerja = 30.0;
    String skalaPenilaian = 'ABCDE'; // Default skala penilaian
    
    if (bobotData.isNotEmpty) {
      bobotTugas = (bobotData.first['bobot_tugas'] as num).toDouble();
      bobotUTS = (bobotData.first['bobot_uts'] as num).toDouble();
      bobotUAS = (bobotData.first['bobot_uas'] as num).toDouble();
      bobotPresensi = (bobotData.first['bobot_presensi'] as num).toDouble();
      bobotProsesKerja = (bobotData.first['bobot_proses_kerja'] as num?)?.toDouble() ?? 15.0;
      bobotHasilKerja = (bobotData.first['bobot_hasil_kerja'] as num?)?.toDouble() ?? 15.0;
      // Ambil skala penilaian dari database atau gunakan default jika tidak ada
      skalaPenilaian = bobotData.first['skala_penilaian'] as String? ?? 'ABCDE';
    }
    
    if (nilaiData.isNotEmpty) {
      final nilai = nilaiData.first;
      
      // Hitung nilai TG yang benar menggunakan formula: rata-rata tugas biasa × 0.5 + tugas besar × 0.5
      double nilaiTugas = 0.0;
      
      // Hitung rata-rata tugas biasa
      final tugasBiasaResult = await db.rawQuery('''
        SELECT AVG(nt.nilai) as avg_nilai
        FROM nilai_tugas nt
        JOIN tugas_kelas tk ON nt.tugas_id = tk.id
        WHERE nt.kelas_id = ? AND nt.mahasiswa_id = ? AND nt.nilai IS NOT NULL
        AND (tk.kategori = "Tugas Biasa" OR tk.kategori IS NULL)
      ''', [kelasId, mahasiswaId]);
      
      // Ambil nilai tugas besar
      final tugasBesarResult = await db.rawQuery('''
        SELECT nt.nilai
        FROM nilai_tugas nt
        JOIN tugas_kelas tk ON nt.tugas_id = tk.id
        WHERE nt.kelas_id = ? AND nt.mahasiswa_id = ? AND nt.nilai IS NOT NULL
        AND tk.kategori = "Tugas Besar"
        ORDER BY nt.id DESC
        LIMIT 1
      ''', [kelasId, mahasiswaId]);
      
      // Hitung rata-rata tugas biasa
      final avgTugasBiasa = tugasBiasaResult.isNotEmpty && tugasBiasaResult.first['avg_nilai'] != null
          ? (tugasBiasaResult.first['avg_nilai'] is double 
              ? tugasBiasaResult.first['avg_nilai'] as double
              : double.parse(tugasBiasaResult.first['avg_nilai'].toString()))
          : 0.0;
      
      // Ambil nilai tugas besar (jika ada)
      final nilaiTugasBesar = tugasBesarResult.isNotEmpty && tugasBesarResult.first['nilai'] != null
          ? (tugasBesarResult.first['nilai'] is double 
              ? tugasBesarResult.first['nilai'] as double
              : double.parse(tugasBesarResult.first['nilai'].toString()))
          : 0.0;
      
      // Hitung nilai TG yang benar: (rata-rata tugas biasa × 0.5) + (tugas besar × 0.5)
      nilaiTugas = (avgTugasBiasa * 0.5) + (nilaiTugasBesar * 0.5);
      
      // Tangani nilai null dengan aman menggunakan null-safety untuk komponen lainnya
      final uts = nilai['uts'] != null ? 
          (nilai['uts'] is num ? (nilai['uts'] as num).toDouble() : double.parse(nilai['uts'].toString())) : 0.0;
      final uas = nilai['uas'] != null ? 
          (nilai['uas'] is num ? (nilai['uas'] as num).toDouble() : double.parse(nilai['uas'].toString())) : 0.0;
      final presensi = nilai['presensi'] != null ? 
          (nilai['presensi'] is num ? (nilai['presensi'] as num).toDouble() : double.parse(nilai['presensi'].toString())) : 0.0;
      final prosesKerja = nilai['proses_kerja'] != null ? 
          (nilai['proses_kerja'] is num ? (nilai['proses_kerja'] as num).toDouble() : double.parse(nilai['proses_kerja'].toString())) : 0.0;
      final hasilKerja = nilai['hasil_kerja'] != null ? 
          (nilai['hasil_kerja'] is num ? (nilai['hasil_kerja'] as num).toDouble() : double.parse(nilai['hasil_kerja'].toString())) : 0.0;
      
      // Calculate nilai_akhir with configurable weights menggunakan nilai TG yang benar
      final nilaiAkhir = (nilaiTugas * (bobotTugas/100)) + (uts * (bobotUTS/100)) + 
                         (uas * (bobotUAS/100)) + (presensi * (bobotPresensi/100)) +
                         (prosesKerja * (bobotProsesKerja/100)) + (hasilKerja * (bobotHasilKerja/100));
      
      // Determine grade berdasarkan skala penilaian yang dipilih
      String grade;
      
      // Konversi nilai ke skala yang sesuai
      if (skalaPenilaian == 'ABCDE') {
        // Skala ABCDE dengan sistem baru: E, D, CD, C, BC, B, AB, A
        if (nilaiAkhir >= 80) {
          grade = 'A';
        } else if (nilaiAkhir >= 75) {
          grade = 'AB';
        } else if (nilaiAkhir >= 70) {
          grade = 'B';
        } else if (nilaiAkhir >= 65) {
          grade = 'BC';
        } else if (nilaiAkhir >= 60) {
          grade = 'C';
        } else if (nilaiAkhir >= 55) {
          grade = 'CD';
        } else if (nilaiAkhir >= 40) {
          grade = 'D';
        } else {
          grade = 'E';
        }
      } 
      else if (skalaPenilaian == '1-100') {
        // Skala 1-100
        grade = nilaiAkhir.toStringAsFixed(0); // Bulatkan ke bilangan bulat
      } 
      else if (skalaPenilaian == '1.0-4.0') {
        // Skala 1.0-4.0 (4.0, 3.0, 2.0, 1.0, 0.0)
        if (nilaiAkhir >= 85) {
          grade = '4.0';
        } else if (nilaiAkhir >= 75) {
          grade = '3.0';
        } else if (nilaiAkhir >= 65) {
          grade = '2.0';
        } else if (nilaiAkhir >= 50) {
          grade = '1.0';
        } else {
          grade = '0.0';
        }
      } 
      else {
        // Default ke ABCDE jika skala tidak dikenal dengan sistem baru
        if (nilaiAkhir >= 80) {
          grade = 'A';
        } else if (nilaiAkhir >= 75) {
          grade = 'AB';
        } else if (nilaiAkhir >= 70) {
          grade = 'B';
        } else if (nilaiAkhir >= 65) {
          grade = 'BC';
        } else if (nilaiAkhir >= 60) {
          grade = 'C';
        } else if (nilaiAkhir >= 55) {
          grade = 'CD';
        } else if (nilaiAkhir >= 40) {
          grade = 'D';
        } else {
          grade = 'E';
        }
      }
      
      // Update nilai_akhir dan grade
      await db.update(
        'nilai_kelas',
        {
          'nilai_akhir': nilaiAkhir, // Simpan nilai asli 0-100
          'grade': grade, // Simpan grade sesuai skala yang dipilih
        },
        where: 'kelas_id = ? AND mahasiswa_id = ?',
        whereArgs: [kelasId, mahasiswaId],
      );
    }
  }
  
  Future<void> _updateAverageTugasNilai(int kelasId, int mahasiswaId) async {
    final db = await instance.database;
    
    try {
      // Pastikan tabel nilai_kelas ada
      await db.execute('''
        CREATE TABLE IF NOT EXISTS nilai_kelas (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          kelas_id INTEGER,
          mahasiswa_id INTEGER,
          tugas REAL DEFAULT 0,
          uts REAL DEFAULT 0,
          uas REAL DEFAULT 0,
          presensi REAL DEFAULT 0,
          nilai_akhir REAL DEFAULT 0,
          grade TEXT,
          keterangan_uts TEXT,
          keterangan_uas TEXT,
          UNIQUE(kelas_id, mahasiswa_id)
        )
      ''');
      
      // Hitung nilai tugas dengan formula: rata-rata tugas biasa + tugas besar 50%
      // print('Menghitung nilai tugas untuk Mahasiswa ID: $mahasiswaId di Kelas ID: $kelasId');
      
      // Debug: Ambil detail semua tugas biasa untuk debugging
      final tugasBiasaDebug = await db.rawQuery('''
        SELECT nt.nilai, tk.judul, tk.kategori
        FROM nilai_tugas nt
        JOIN tugas_kelas tk ON nt.tugas_id = tk.id
        WHERE nt.kelas_id = ? AND nt.mahasiswa_id = ? AND nt.nilai IS NOT NULL
        AND (tk.kategori = "Tugas Biasa" OR tk.kategori IS NULL)
        ORDER BY nt.id
      ''', [kelasId, mahasiswaId]);
      
      print('=== DEBUG DETAIL TUGAS BIASA ===');
      for (var tugas in tugasBiasaDebug) {
        print('Tugas: ${tugas['judul']}, Kategori: ${tugas['kategori']}, Nilai: ${tugas['nilai']}');
      }
      print('=== END DEBUG DETAIL ===');
      
      // Hitung rata-rata tugas biasa
      final tugasBiasaResult = await db.rawQuery('''
        SELECT AVG(nt.nilai) as avg_nilai
        FROM nilai_tugas nt
        JOIN tugas_kelas tk ON nt.tugas_id = tk.id
        WHERE nt.kelas_id = ? AND nt.mahasiswa_id = ? AND nt.nilai IS NOT NULL
        AND (tk.kategori = "Tugas Biasa" OR tk.kategori IS NULL)
      ''', [kelasId, mahasiswaId]);
      
      // Debug: Ambil detail tugas besar untuk debugging
      final tugasBesarDebug = await db.rawQuery('''
        SELECT nt.nilai, tk.judul, tk.kategori
        FROM nilai_tugas nt
        JOIN tugas_kelas tk ON nt.tugas_id = tk.id
        WHERE nt.kelas_id = ? AND nt.mahasiswa_id = ? AND nt.nilai IS NOT NULL
        AND tk.kategori = "Tugas Besar"
        ORDER BY nt.id DESC
      ''', [kelasId, mahasiswaId]);
      
      print('=== DEBUG DETAIL TUGAS BESAR ===');
      for (var tugas in tugasBesarDebug) {
        print('Tugas: ${tugas['judul']}, Kategori: ${tugas['kategori']}, Nilai: ${tugas['nilai']}');
      }
      print('=== END DEBUG DETAIL ===');
      
      // Ambil nilai tugas besar
      final tugasBesarResult = await db.rawQuery('''
        SELECT nt.nilai
        FROM nilai_tugas nt
        JOIN tugas_kelas tk ON nt.tugas_id = tk.id
        WHERE nt.kelas_id = ? AND nt.mahasiswa_id = ? AND nt.nilai IS NOT NULL
        AND tk.kategori = "Tugas Besar"
        ORDER BY nt.id DESC
        LIMIT 1
      ''', [kelasId, mahasiswaId]);
      
      // Hitung rata-rata tugas biasa
      final avgTugasBiasa = tugasBiasaResult.isNotEmpty && tugasBiasaResult.first['avg_nilai'] != null
          ? (tugasBiasaResult.first['avg_nilai'] is double 
              ? tugasBiasaResult.first['avg_nilai'] as double
              : double.parse(tugasBiasaResult.first['avg_nilai'].toString()))
          : 0.0;
      
      // Ambil nilai tugas besar (jika ada)
      final nilaiTugasBesar = tugasBesarResult.isNotEmpty && tugasBesarResult.first['nilai'] != null
          ? (tugasBesarResult.first['nilai'] is double 
              ? tugasBesarResult.first['nilai'] as double
              : double.parse(tugasBesarResult.first['nilai'].toString()))
          : 0.0;
      
      // Debug: Print nilai-nilai untuk debugging
      print('=== DEBUG PERHITUNGAN NILAI TUGAS ===');
      print('Mahasiswa ID: $mahasiswaId');
      print('Rata-rata Tugas Biasa (R): $avgTugasBiasa');
      print('Nilai Tugas Besar (TB): $nilaiTugasBesar');
      
      // Formula: Tugas = (0.5 × TB) + (0.5 × R)
      // TB = Nilai tugas besar, R = Rata-rata tugas biasa
      final double avgNilai = (nilaiTugasBesar * 0.5) + (avgTugasBiasa * 0.5);
      
      // Debug: Print hasil perhitungan
      print('Hasil perhitungan: (0.5 × $nilaiTugasBesar) + (0.5 × $avgTugasBiasa) = $avgNilai');
      
      // Validasi: Pastikan nilai tidak melebihi 100
      if (avgNilai > 100.0) {
        print('WARNING: Nilai tugas melebihi 100! Nilai: $avgNilai');
        print('Kemungkinan ada masalah dengan data input atau perhitungan');
      }
      
      print('=== END DEBUG ===');
      
      // print('Nilai rata-rata tugas: $avgNilai');
      
      // Cek apakah record nilai_kelas sudah ada
      final existing = await db.query(
        'nilai_kelas',
        where: 'kelas_id = ? AND mahasiswa_id = ?',
        whereArgs: [kelasId, mahasiswaId],
      );
      
      final Map<String, Object?> nilaiData = {'tugas': avgNilai};
      
      if (existing.isNotEmpty) {
        // Update nilai tugas pada record yang sudah ada
        // print('Mengupdate nilai tugas di nilai_kelas yang sudah ada');
        await db.update(
          'nilai_kelas',
          nilaiData,
          where: 'kelas_id = ? AND mahasiswa_id = ?',
          whereArgs: [kelasId, mahasiswaId],
        );
      } else {
        // Buat record baru jika belum ada
        // print('Membuat record baru di nilai_kelas');
        nilaiData['kelas_id'] = kelasId;
        nilaiData['mahasiswa_id'] = mahasiswaId;
        nilaiData['uts'] = 0;
        nilaiData['uas'] = 0;
        nilaiData['presensi'] = 0;
        nilaiData['proses_kerja'] = 0;
        nilaiData['hasil_kerja'] = 0;
        await db.insert('nilai_kelas', nilaiData);
      }
      
      // Update nilai_akhir dan grade
      // print('Mengupdate nilai akhir');
      await _updateNilaiAkhir(kelasId, mahasiswaId);
      
      // Debug: Periksa nilai yang tersimpan setelah update
      await checkStoredNilaiTugas(kelasId, mahasiswaId);
    } catch (e) {
      // print('Error saat mengupdate rata-rata nilai tugas: $e');
      // Tidak perlu melempar error kembali agar proses simpan nilai tetap selesai
    }
  }
  
  /*
    * DEBUGGING METHODS UNTUK NILAI TUGAS
    * 
    * Gunakan method-method berikut untuk debugging masalah perhitungan nilai tugas:
    * 
    * 1. debugNilaiTugas(kelasId, mahasiswaId) - Menampilkan detail perhitungan
    * 2. checkStoredNilaiTugas(kelasId, mahasiswaId) - Memeriksa nilai tersimpan
    * 3. fixIncorrectNilaiTugas(kelasId, mahasiswaId) - Memperbaiki nilai yang salah
    * 4. recalculateAllNilaiTugas(kelasId) - Recalculate semua mahasiswa di kelas
    * 5. findAndFixIncorrectValues(kelasId) - Cari dan perbaiki nilai yang tidak wajar
    * 
    * Contoh penggunaan:
    * await DatabaseHelper.instance.fixIncorrectNilaiTugas(1, 2); // Kelas ID 1, Mahasiswa ID 2
    * await DatabaseHelper.instance.findAndFixIncorrectValues(1); // Perbaiki semua nilai tidak wajar di kelas 1
    */
  
  // Method untuk reset dan recalculate nilai tugas yang salah
  Future<void> fixIncorrectNilaiTugas(int kelasId, int mahasiswaId) async {
    final db = await instance.database;
    
    print('=== FIXING INCORRECT NILAI TUGAS ===');
    print('Kelas ID: $kelasId, Mahasiswa ID: $mahasiswaId');
    
    // Reset nilai tugas di tabel nilai_kelas
    await db.update(
      'nilai_kelas',
      {'tugas': 0.0},
      where: 'kelas_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, mahasiswaId],
    );
    
    print('Nilai tugas direset ke 0');
    
    // Recalculate dengan method yang sudah diperbaiki
    await _updateAverageTugasNilai(kelasId, mahasiswaId);
    
    print('=== FIX COMPLETE ===');
  }
  
  // Method untuk memaksa recalculate semua nilai tugas di kelas
  Future<void> recalculateAllNilaiTugas(int kelasId) async {
    final db = await instance.database;
    
    // Ambil semua mahasiswa di kelas ini
    final mahasiswaList = await db.rawQuery('''
      SELECT DISTINCT m.id, m.nama
      FROM mahasiswa m
      JOIN kelas_mahasiswa km ON m.id = km.mahasiswa_id
      WHERE km.kelas_id = ?
    ''', [kelasId]);
    
    print('=== RECALCULATING ALL NILAI TUGAS ===');
    print('Kelas ID: $kelasId');
    print('Jumlah mahasiswa: ${mahasiswaList.length}');
    
    for (var mahasiswa in mahasiswaList) {
      final mahasiswaId = mahasiswa['id'] as int;
      final nama = mahasiswa['nama'];
      print('Recalculating untuk: $nama (ID: $mahasiswaId)');
      
      await _updateAverageTugasNilai(kelasId, mahasiswaId);
    }
    
    print('=== RECALCULATION COMPLETE ===');
   }
   
   // Method untuk mencari dan memperbaiki nilai tugas yang tidak wajar
   Future<void> findAndFixIncorrectValues(int kelasId) async {
     final db = await instance.database;
     
     print('=== MENCARI NILAI TUGAS YANG TIDAK WAJAR ===');
     
     // Cari nilai tugas yang melebihi 100 atau tidak wajar
     final incorrectValues = await db.rawQuery('''
       SELECT nk.mahasiswa_id, nk.tugas, m.nama
       FROM nilai_kelas nk
       JOIN mahasiswa m ON nk.mahasiswa_id = m.id
       WHERE nk.kelas_id = ? AND (nk.tugas > 100 OR nk.tugas < 0)
     ''', [kelasId]);
     
     if (incorrectValues.isEmpty) {
       print('Tidak ditemukan nilai tugas yang tidak wajar');
       return;
     }
     
     print('Ditemukan ${incorrectValues.length} nilai tugas yang tidak wajar:');
     
     for (var record in incorrectValues) {
       final mahasiswaId = record['mahasiswa_id'] as int;
       final nilaiSalah = record['tugas'];
       final nama = record['nama'];
       
       print('- $nama (ID: $mahasiswaId): Nilai $nilaiSalah');
       
       // Perbaiki nilai yang salah
       await fixIncorrectNilaiTugas(kelasId, mahasiswaId);
     }
     
     print('=== PERBAIKAN SELESAI ===');
   }
   
   // Method untuk memeriksa nilai yang tersimpan di database
  Future<Map<String, dynamic>> checkStoredNilaiTugas(int kelasId, int mahasiswaId) async {
    final db = await instance.database;
    
    // Ambil nilai yang tersimpan di tabel nilai_kelas
    final nilaiKelasResult = await db.query(
      'nilai_kelas',
      where: 'kelas_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, mahasiswaId],
    );
    
    print('=== NILAI TERSIMPAN DI DATABASE ===');
    if (nilaiKelasResult.isNotEmpty) {
      final storedTugas = nilaiKelasResult.first['tugas'];
      print('Nilai tugas tersimpan: $storedTugas');
    } else {
      print('Tidak ada nilai tersimpan untuk mahasiswa ini');
    }
    print('=== END STORED VALUES ===');
    
    return nilaiKelasResult.isNotEmpty ? nilaiKelasResult.first : {};
  }
  
  // Method untuk debugging perhitungan nilai tugas
  Future<Map<String, dynamic>> debugNilaiTugas(int kelasId, int mahasiswaId) async {
    final db = await instance.database;
    
    // Ambil semua nilai tugas biasa
    final tugasBiasaDetail = await db.rawQuery('''
      SELECT nt.nilai, tk.judul, tk.kategori
      FROM nilai_tugas nt
      JOIN tugas_kelas tk ON nt.tugas_id = tk.id
      WHERE nt.kelas_id = ? AND nt.mahasiswa_id = ? AND nt.nilai IS NOT NULL
      AND (tk.kategori = "Tugas Biasa" OR tk.kategori IS NULL)
      ORDER BY nt.id
    ''', [kelasId, mahasiswaId]);
    
    // Ambil nilai tugas besar
    final tugasBesarDetail = await db.rawQuery('''
      SELECT nt.nilai, tk.judul, tk.kategori
      FROM nilai_tugas nt
      JOIN tugas_kelas tk ON nt.tugas_id = tk.id
      WHERE nt.kelas_id = ? AND nt.mahasiswa_id = ? AND nt.nilai IS NOT NULL
      AND tk.kategori = "Tugas Besar"
      ORDER BY nt.id DESC
    ''', [kelasId, mahasiswaId]);
    
    // Hitung rata-rata tugas biasa
    double totalTugasBiasa = 0;
    int countTugasBiasa = 0;
    for (var tugas in tugasBiasaDetail) {
      totalTugasBiasa += (tugas['nilai'] as num).toDouble();
      countTugasBiasa++;
    }
    final avgTugasBiasa = countTugasBiasa > 0 ? totalTugasBiasa / countTugasBiasa : 0.0;
    
    // Ambil nilai tugas besar terbaru
    final nilaiTugasBesar = tugasBesarDetail.isNotEmpty 
        ? (tugasBesarDetail.first['nilai'] as num).toDouble() 
        : 0.0;
    
    // Hitung nilai akhir tugas
    final nilaiAkhirTugas = (nilaiTugasBesar * 0.5) + (avgTugasBiasa * 0.5);
    
    return {
      'mahasiswa_id': mahasiswaId,
      'kelas_id': kelasId,
      'tugas_biasa_detail': tugasBiasaDetail,
      'tugas_besar_detail': tugasBesarDetail,
      'total_tugas_biasa': totalTugasBiasa,
      'count_tugas_biasa': countTugasBiasa,
      'avg_tugas_biasa': avgTugasBiasa,
      'nilai_tugas_besar': nilaiTugasBesar,
      'nilai_akhir_tugas': nilaiAkhirTugas,
      'rumus': '(0.5 × $nilaiTugasBesar) + (0.5 × $avgTugasBiasa) = $nilaiAkhirTugas'
    };
  }
  
  // Methods for task grading
  // Metode untuk memverifikasi apakah nilai tugas untuk mahasiswa tertentu sudah tersimpan
  Future<List<Map<String, dynamic>>> queryNilaiTugas(int kelasId, int tugasId, int mahasiswaId) async {
    final db = await instance.database;
    try {
      final result = await db.query(
        'nilai_tugas',
        where: 'kelas_id = ? AND tugas_id = ? AND mahasiswa_id = ?',
        whereArgs: [kelasId, tugasId, mahasiswaId],
      );
      // print('Verifikasi nilai tugas: Ditemukan ${result.length} baris');
      return result;
    } catch (e) {
      // print('Error saat queryNilaiTugas: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getNilaiTugasByKelasAndTugas(int kelasId, int tugasId) async {
    final db = await instance.database;
    
    try {
      // print('Mengambil nilai tugas untuk Kelas ID: $kelasId, Tugas ID: $tugasId');
      
      // Create nilai_tugas table if it doesn't exist
      await db.execute('''
        CREATE TABLE IF NOT EXISTS nilai_tugas (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          kelas_id INTEGER,
          tugas_id INTEGER,
          mahasiswa_id INTEGER,
          nilai REAL,
          keterangan TEXT,
          FOREIGN KEY (kelas_id) REFERENCES kelas (id),
          FOREIGN KEY (tugas_id) REFERENCES tugas_kelas (id),
          FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id),
          UNIQUE(kelas_id, tugas_id, mahasiswa_id)
        )
      ''');
      
      // Periksa apakah nilai-nilai tugas ada
      final nilaiCheck = await db.query('nilai_tugas',
        where: 'kelas_id = ? AND tugas_id = ?',
        whereArgs: [kelasId, tugasId]);
        
      // print('Ditemukan ${nilaiCheck.length} nilai tugas yang tersimpan');
      
      // Query yang lebih jelas untuk mendapatkan nilai tugas
      final result = await db.rawQuery('''
        SELECT 
          m.id as mahasiswa_id, 
          m.nama as nama_mahasiswa, 
          m.nim,
          nt.nilai, 
          nt.keterangan
        FROM mahasiswa m
        JOIN kelas_mahasiswa km ON m.id = km.mahasiswa_id AND km.kelas_id = ?
        LEFT JOIN nilai_tugas nt ON m.id = nt.mahasiswa_id AND nt.tugas_id = ? AND nt.kelas_id = ?
        ORDER BY m.nama
      ''', [kelasId, tugasId, kelasId]);
      
      // print('Query nilai tugas mengembalikan ${result.length} baris');
      for (var row in result) {
        // print('Mahasiswa ID: ${row['mahasiswa_id']}, Nama: ${row['nama_mahasiswa']}, Nilai: ${row['nilai']}');
      }
      
      return result;
    } catch (e) {
      // print('Error dalam getNilaiTugasByKelasAndTugas: $e');
      rethrow;
    }
  }
  
  Future<void> updateNilaiTugas(int kelasId, int tugasId, int mahasiswaId, double nilai, {String? keterangan}) async {
    final db = await instance.database;
  
    // Pastikan tabel nilai_tugas ada
    await db.execute('''
      CREATE TABLE IF NOT EXISTS nilai_tugas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER,
        tugas_id INTEGER,
        mahasiswa_id INTEGER,
        nilai REAL,
        keterangan TEXT,
        FOREIGN KEY (kelas_id) REFERENCES kelas (id),
        FOREIGN KEY (tugas_id) REFERENCES tugas_kelas (id),
        FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id),
        UNIQUE(kelas_id, tugas_id, mahasiswa_id)
      )
    ''');

    try {
      // Debug info
      // print('Menyimpan nilai tugas:\nKelas ID: $kelasId\nTugas ID: $tugasId\nMahasiswa ID: $mahasiswaId\nNilai: $nilai\nKeterangan: $keterangan');
      
      // Gunakan Map<String, Object?> untuk mencegah error tipe data
      final Map<String, Object?> nilaiData = {
        'kelas_id': kelasId,
        'tugas_id': tugasId,
        'mahasiswa_id': mahasiswaId,
        'nilai': nilai,
        'keterangan': keterangan,
      };
      
      // Gunakan insert dengan konflict strategy replace untuk menyederhanakan operasi
      final result = await db.insert(
        'nilai_tugas',
        nilaiData,
        conflictAlgorithm: ConflictAlgorithm.replace, // Akan mengupdate jika data sudah ada
      );
      
      // print('Hasil operasi database: ID $result');
      
      // Update nilai_kelas.tugas dengan rata-rata semua nilai tugas
      await _updateAverageTugasNilai(kelasId, mahasiswaId);
      
      // print('Berhasil mengupdate nilai rata-rata');
    } catch (e) {
      // print('Error saat menyimpan nilai tugas: $e');
      rethrow; // Lempar error untuk ditangani oleh caller
    }
  }
  
  // Get bobot penilaian untuk sebuah kelas
  Future<Map<String, dynamic>> getBobotPenilaian(int kelasId) async {
    final db = await instance.database;
    
    // Pastikan kolom skala_penilaian ada sebelum melakukan operasi
    await ensureSkalaPenilaianColumn();
    
    // Create default if not exists
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bobot_penilaian (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER UNIQUE,
        bobot_tugas REAL DEFAULT 5.0,
        bobot_uts REAL DEFAULT 15.0,
        bobot_uas REAL DEFAULT 20.0,
        bobot_presensi REAL DEFAULT 10.0,
        bobot_proses_kerja REAL DEFAULT 20.0,
        bobot_hasil_kerja REAL DEFAULT 30.0,
        skala_penilaian TEXT DEFAULT 'ABCDE',
        FOREIGN KEY (kelas_id) REFERENCES kelas (id)
      )
    ''');
    
    final result = await db.query(
      'bobot_penilaian',
      where: 'kelas_id = ?',
      whereArgs: [kelasId],
    );
    
    if (result.isEmpty) {
      // Create default configuration
      final id = await db.insert('bobot_penilaian', {
        'kelas_id': kelasId,
        'bobot_tugas': 5.0,
        'bobot_uts': 15.0,
        'bobot_uas': 20.0,
        'bobot_presensi': 10.0,
        'bobot_proses_kerja': 20.0,
        'bobot_hasil_kerja': 30.0,
        'skala_penilaian': 'ABCDE',
      });
      
      return {
        'id': id,
        'kelas_id': kelasId,
        'bobot_tugas': 5.0,
        'bobot_uts': 15.0,
        'bobot_uas': 20.0,
        'bobot_presensi': 10.0,
        'bobot_proses_kerja': 20.0,
        'bobot_hasil_kerja': 30.0,
        'skala_penilaian': 'ABCDE',
      };
    }
    
    return result.first;
  }
  
  // Update bobot penilaian
  Future<void> updateBobotPenilaian(int kelasId, {
    required double bobotTugas,
    required double bobotUts,
    required double bobotUas,
    required double bobotPresensi,
    double bobotProsesKerja = 0,
    double bobotHasilKerja = 0,
  }) async {
    final db = await instance.database;
    
    // Pastikan kolom skala_penilaian ada sebelum melakukan operasi
    await ensureSkalaPenilaianColumn();
    
    // Make sure the total is 100%
    final total = bobotTugas + bobotUts + bobotUas + bobotPresensi + bobotProsesKerja + bobotHasilKerja;
    if (total != 100.0) {
      throw Exception('Total bobot harus 100%');
    }
    
    // Ensure bobot_penilaian table has the new columns
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bobot_penilaian (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER,
        bobot_tugas REAL DEFAULT 0,
        bobot_uts REAL DEFAULT 0,
        bobot_uas REAL DEFAULT 0,
        bobot_presensi REAL DEFAULT 0,
        bobot_proses_kerja REAL DEFAULT 0,
        bobot_hasil_kerja REAL DEFAULT 0,
        skala_penilaian TEXT DEFAULT 'ABCDE',
        FOREIGN KEY (kelas_id) REFERENCES kelas (id)
      )
    ''');
    
    // Add columns if they don't exist
    try {
      await db.execute('ALTER TABLE bobot_penilaian ADD COLUMN bobot_proses_kerja REAL DEFAULT 0');
    } catch (e) {
      // Column already exists
    }
    
    try {
      await db.execute('ALTER TABLE bobot_penilaian ADD COLUMN bobot_hasil_kerja REAL DEFAULT 0');
    } catch (e) {
      // Column already exists
    }
    
    final existingBobot = await db.query(
      'bobot_penilaian',
      where: 'kelas_id = ?',
      whereArgs: [kelasId],
    );
    
    if (existingBobot.isEmpty) {
      await db.insert('bobot_penilaian', {
        'kelas_id': kelasId,
        'bobot_tugas': bobotTugas,
        'bobot_uts': bobotUts,
        'bobot_uas': bobotUas,
        'bobot_presensi': bobotPresensi,
        'bobot_proses_kerja': bobotProsesKerja,
        'bobot_hasil_kerja': bobotHasilKerja,
        'skala_penilaian': 'ABCDE',
      });
    } else {
      await db.update(
        'bobot_penilaian',
        {
          'bobot_tugas': bobotTugas,
          'bobot_uts': bobotUts,
          'bobot_uas': bobotUas,
          'bobot_presensi': bobotPresensi,
          'bobot_proses_kerja': bobotProsesKerja,
          'bobot_hasil_kerja': bobotHasilKerja,
        },
        where: 'kelas_id = ?',
        whereArgs: [kelasId],
      );
    }
    
    // Update semua nilai akhir mahasiswa di kelas ini
    await _updateAllNilaiAkhirKelas(kelasId);
  }
  
  // Update semua nilai akhir untuk semua mahasiswa di kelas
  Future<void> _updateAllNilaiAkhirKelas(int kelasId) async {
    final db = await instance.database;
    
    final mahasiswaList = await db.query(
      'kelas_mahasiswa',
      columns: ['mahasiswa_id'],
      where: 'kelas_id = ?',
      whereArgs: [kelasId],
    );
    
    for (var mahasiswa in mahasiswaList) {
      final mahasiswaId = mahasiswa['mahasiswa_id'] as int;
      await _updateNilaiAkhir(kelasId, mahasiswaId);
    }
  }

  // Methods for UTS and UAS grading
  Future<List<Map<String, dynamic>>> getMahasiswaByKelasWithNilai(int kelasId) async {
    final db = await instance.database;
    
    // Pastikan kolom proses_kerja dan hasil_kerja ada sebelum query
    await ensureProsesHasilKerjaColumns();
    
    // Pastikan tabel nilai_kelas memiliki kolom yang dibutuhkan
    await db.execute('''
      CREATE TABLE IF NOT EXISTS nilai_kelas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kelas_id INTEGER,
        mahasiswa_id INTEGER,
        tugas REAL DEFAULT 0,
        uts REAL DEFAULT 0,
        uas REAL DEFAULT 0,
        presensi REAL DEFAULT 0,
        nilai_akhir REAL DEFAULT 0,
        grade TEXT,
        keterangan_uts TEXT,
        keterangan_uas TEXT,
        FOREIGN KEY (kelas_id) REFERENCES kelas (id),
        FOREIGN KEY (mahasiswa_id) REFERENCES mahasiswa (id)
      )
    ''');

    // Dapatkan jumlah pertemuan dari kelas
    final kelasData = await db.query('kelas', where: 'id = ?', whereArgs: [kelasId]);
    int jumlahPertemuan = 1; // Default 1 pertemuan
    
    if (kelasData.isNotEmpty) {
      jumlahPertemuan = kelasData.first['jumlah_pertemuan'] as int? ?? 1;
    }
    
    // Cek jumlah pertemuan dari tabel pertemuan
    try {
      // Cek apakah tabel pertemuan_kelas ada
      final pertemuanTableCheck = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='pertemuan_kelas'");
      if (pertemuanTableCheck.isNotEmpty) {
        // Hitung jumlah pertemuan yang sudah dilaksanakan
        final pertemuanData = await db.rawQuery(
          'SELECT COUNT(*) as jumlah_pertemuan FROM pertemuan_kelas WHERE kelas_id = ?', 
          [kelasId]
        );
        
        if (pertemuanData.isNotEmpty && pertemuanData.first['jumlah_pertemuan'] != null) {
          // Pastikan konversi jumlah pertemuan ke integer
          final count = int.parse(pertemuanData.first['jumlah_pertemuan'].toString());
          if (count > 0) {
            jumlahPertemuan = count;
            // print('Jumlah pertemuan dari tabel pertemuan_kelas: $jumlahPertemuan');
          }
        }
      }
      
      // Jika tidak ada data dari pertemuan_kelas, coba cek di presensi_pertemuan
      if (jumlahPertemuan <= 1) {
        final presensiPertemuanCheck = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='presensi_pertemuan'");
        if (presensiPertemuanCheck.isNotEmpty) {
          final pertemuanData = await db.rawQuery(
            'SELECT COUNT(DISTINCT pertemuan_ke) as jumlah_pertemuan FROM presensi_pertemuan WHERE kelas_id = ?', 
            [kelasId]
          );
          
          if (pertemuanData.isNotEmpty && pertemuanData.first['jumlah_pertemuan'] != null) {
            final count = int.parse(pertemuanData.first['jumlah_pertemuan'].toString());
            if (count > 0) {
              jumlahPertemuan = count;
              // print('Jumlah pertemuan dari tabel presensi_pertemuan: $jumlahPertemuan');
            }
          }
        }
      }
    } catch (e) {
      // print('Error saat memeriksa data pertemuan: $e');
    }

    // Cek apakah tabel presensi_pertemuan ada dan ambil jumlah pertemuan yang sebenarnya
    bool hasPresensiPertemuanTable = false;
    try {
      final tableCheck = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='presensi_pertemuan'");
      hasPresensiPertemuanTable = tableCheck.isNotEmpty;
      
      if (hasPresensiPertemuanTable) {
        final pertemuanData = await db.rawQuery(
          'SELECT COUNT(DISTINCT pertemuan_ke) as jumlah_pertemuan FROM presensi_pertemuan WHERE kelas_id = ?', 
          [kelasId]
        );
        
        if (pertemuanData.isNotEmpty && pertemuanData.first['jumlah_pertemuan'] != null) {
          final count = int.parse(pertemuanData.first['jumlah_pertemuan'].toString());
          if (count > 0) {
            jumlahPertemuan = count;
          }
        }
      }
    } catch (e) {
      // print('Error saat memeriksa data pertemuan: $e');
    }

    // Dapatkan data mahasiswa dengan nilai
    final mahasiswaData = await db.rawQuery('''
      SELECT 
        m.id as mahasiswa_id,
        m.nama,
        m.nim,
        IFNULL(nk.tugas, 0) as tugas_original,
        IFNULL(nk.uts, 0) as uts,
        IFNULL(nk.uas, 0) as uas,
        IFNULL(nk.presensi, 0) as presensi_nilai,
        IFNULL(nk.proses_kerja, 0) as proses_kerja,
        IFNULL(nk.hasil_kerja, 0) as hasil_kerja,
        IFNULL(nk.nilai_akhir, 0) as nilai_akhir,
        nk.grade,
        -- Hitung nilai R + TB untuk setiap mahasiswa
        IFNULL(
          (SELECT AVG(nt2.nilai) FROM nilai_tugas nt2 
           JOIN tugas_kelas tk ON nt2.tugas_id = tk.id 
           WHERE nt2.mahasiswa_id = m.id AND nt2.kelas_id = km.kelas_id 
           AND (tk.kategori = 'Tugas Biasa' OR tk.kategori IS NULL)), 
          0
        ) as tugas_r_plus_tb
      FROM mahasiswa m
      JOIN kelas_mahasiswa km ON m.id = km.mahasiswa_id
      LEFT JOIN nilai_kelas nk ON m.id = nk.mahasiswa_id AND nk.kelas_id = km.kelas_id
      LEFT JOIN nilai_tugas nt ON nt.mahasiswa_id = m.id AND nt.kelas_id = km.kelas_id
      WHERE km.kelas_id = ?
      GROUP BY m.id, m.nama, m.nim, nk.tugas, nk.uts, nk.uas, nk.presensi, nk.proses_kerja, nk.hasil_kerja, nk.nilai_akhir, nk.grade
      ORDER BY m.nama
    ''', [kelasId]);
    
    // Untuk setiap mahasiswa, ambil data presensi yang aktual
    List<Map<String, dynamic>> result = [];
    
    // Cek apakah tabel presensi_mahasiswa ada
    bool hasPresensiMahasiswaTable = false;
    try {
      final tableCheck = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='presensi_mahasiswa'");
      hasPresensiMahasiswaTable = tableCheck.isNotEmpty;
    } catch (e) {
      // print('Error saat memeriksa tabel presensi_mahasiswa: $e');
    }

    for (var mahasiswa in mahasiswaData) {
      final mahasiswaId = mahasiswa['mahasiswa_id'];
      int jumlahHadir = 0;
      double presensiPersen = 0;
      
      // Hitung kehadiran dari data presensi jika tabelnya ada
      if (hasPresensiMahasiswaTable) {
        try {
          // Debug: Memeriksa nilai mahasiswaId dan kelasId
          // print('Query presensi untuk mahasiswaId: $mahasiswaId, kelasId: $kelasId');
        
          // Ambil semua pertemuan yang ada untuk kelas ini
          final pertemuanQuery = await db.rawQuery('''
            SELECT id FROM pertemuan_kelas WHERE kelas_id = ?
          ''', [kelasId]);
          
          final pertemuanIds = pertemuanQuery.map((p) => p['id'] as int).toList();
          // print('Jumlah pertemuan untuk kelas $kelasId: ${pertemuanIds.length}');
          
          // Set jumlahPertemuan berdasarkan data aktual pertemuan
          jumlahPertemuan = pertemuanIds.length;
          if (jumlahPertemuan == 0) {
            jumlahPertemuan = 1; // Default minimal 1 pertemuan
          }
          
          // Hitung kehadiran dari tabel kehadiran_kelas
          // Pertama cek apakah tabel memiliki kolom status
          final tableInfo = await db.rawQuery("PRAGMA table_info(kehadiran_kelas)");
          final hasStatusColumn = tableInfo.any((column) => column['name'] == 'status');
          
          // Jika pertemuanIds kosong, gunakan query yang lebih sederhana
          List<Map<String, Object?>> presensiData;
          
          if (pertemuanIds.isEmpty) {
            presensiData = hasStatusColumn ?
              await db.rawQuery('''
                SELECT COUNT(*) as jumlah_hadir 
                FROM kehadiran_kelas 
                WHERE mahasiswa_id = ? AND kelas_id = ? AND (status = 'hadir')
              ''', [mahasiswaId, kelasId]) :
              await db.rawQuery('''
                SELECT COUNT(*) as jumlah_hadir 
                FROM kehadiran_kelas 
                WHERE mahasiswa_id = ? AND kelas_id = ? AND hadir = 1
              ''', [mahasiswaId, kelasId]);
          } else {
            // Jika ada pertemuan, gunakan query yang lebih spesifik untuk mendapatkan jumlah kehadiran
            String placeholders = pertemuanIds.map((id) => '?').join(',');
            presensiData = hasStatusColumn ?
              await db.rawQuery('''
                SELECT COUNT(*) as jumlah_hadir 
                FROM kehadiran_kelas 
                WHERE mahasiswa_id = ? AND kelas_id = ? AND pertemuan_id IN ($placeholders) AND (status = 'hadir')
              ''', [mahasiswaId, kelasId, ...pertemuanIds]) :
              await db.rawQuery('''
                SELECT COUNT(*) as jumlah_hadir 
                FROM kehadiran_kelas 
                WHERE mahasiswa_id = ? AND kelas_id = ? AND pertemuan_id IN ($placeholders) AND hadir = 1
              ''', [mahasiswaId, kelasId, ...pertemuanIds]);
          }
          
          // Debugging
          // print('Query kehadiran untuk mahasiswa $mahasiswaId, kelas $kelasId: ${presensiData.toString()}');
          
          // Debug: Memeriksa hasil query
          // print('Hasil query kehadiran: ${presensiData.toString()}');
          
          if (presensiData.isNotEmpty && presensiData.first['jumlah_hadir'] != null) {
            // Pastikan jumlah_hadir dikonversi dengan benar ke integer
            jumlahHadir = int.parse(presensiData.first['jumlah_hadir'].toString());
            
            // Pastikan ada setidaknya 1 kehadiran jika data ada
            if (jumlahHadir == 0) {
              // Coba hitung berapa kali mahasiswa hadir dengan query alternatif
              final checkHadir = await db.rawQuery('''
                SELECT COUNT(*) as total 
                FROM pertemuan_kelas p 
                JOIN kehadiran_kelas k ON p.id = k.pertemuan_id 
                WHERE k.mahasiswa_id = ? AND k.kelas_id = ? AND k.hadir = 1
              ''', [mahasiswaId, kelasId]);
              
              if (checkHadir.isNotEmpty && checkHadir.first['total'] != null) {
                jumlahHadir = int.parse(checkHadir.first['total'].toString());
                // print('Jumlah hadir setelah pengecekan alternatif: $jumlahHadir');
              }
            }
            
            // Hitung persentase presensi berdasarkan kehadiran aktual
            if (jumlahPertemuan > 0) {
              presensiPersen = (jumlahHadir / jumlahPertemuan) * 100;
            }
            
            // Update nilai presensi di tabel nilai_kelas berdasarkan kehadiran aktual
            await db.rawUpdate('''
              UPDATE nilai_kelas 
              SET presensi = ?
              WHERE kelas_id = ? AND mahasiswa_id = ?
            ''', [presensiPersen, kelasId, mahasiswaId]);
            
            // Hitung ulang nilai akhir setelah memperbarui nilai presensi
            await _updateNilaiAkhir(kelasId, mahasiswaId as int);
          }
        } catch (e) {
          // print('Error mendapatkan atau memperbarui data kehadiran: $e');
          // Gunakan nilai presensi yang sudah ada jika gagal update
          presensiPersen = (mahasiswa['presensi_nilai'] as num?)?.toDouble() ?? 0.0;
          jumlahHadir = ((presensiPersen / 100.0) * jumlahPertemuan).round();
        }
      } else {
        // Jika tidak ada tabel presensi, gunakan nilai presensi yang sudah ada
        presensiPersen = (mahasiswa['presensi_nilai'] as num?)?.toDouble() ?? 0.0;
        jumlahHadir = ((presensiPersen / 100.0) * jumlahPertemuan).round();
      }
      
      // Pastikan jumlah hadir tidak lebih dari jumlah pertemuan
      if (jumlahHadir > jumlahPertemuan) {
        jumlahHadir = jumlahPertemuan;
      }
      
      // Ambil data nilai yang terbaru setelah update
      final updatedNilai = await db.query(
        'nilai_kelas',
        columns: ['tugas', 'uts', 'uas', 'presensi', 'proses_kerja', 'hasil_kerja', 'nilai_akhir', 'grade'],
        where: 'kelas_id = ? AND mahasiswa_id = ?',
        whereArgs: [kelasId, mahasiswaId]
      );

      // Gunakan nilai R + TB sebagai nilai tugas
      final tugasRPlusTB = (mahasiswa['tugas_r_plus_tb'] as num?)?.toDouble() ?? 0.0;
      
      // Gunakan nilai terbaru jika tersedia
      Map<String, dynamic> nilaiData = {};
      if (updatedNilai.isNotEmpty) {
        nilaiData = {
          'tugas': tugasRPlusTB, // Gunakan nilai R + TB sebagai nilai tugas
          'uts': (updatedNilai.first['uts'] as num?)?.toDouble() ?? (mahasiswa['uts'] as num?)?.toDouble() ?? 0.0,
          'uas': (updatedNilai.first['uas'] as num?)?.toDouble() ?? (mahasiswa['uas'] as num?)?.toDouble() ?? 0.0,
          'presensi': (updatedNilai.first['presensi'] as num?)?.toDouble() ?? presensiPersen,
          'proses_kerja': (updatedNilai.first['proses_kerja'] as num?)?.toDouble() ?? (mahasiswa['proses_kerja'] as num?)?.toDouble() ?? 0.0,
          'hasil_kerja': (updatedNilai.first['hasil_kerja'] as num?)?.toDouble() ?? (mahasiswa['hasil_kerja'] as num?)?.toDouble() ?? 0.0,
          'nilai_akhir': (updatedNilai.first['nilai_akhir'] as num?)?.toDouble() ?? (mahasiswa['nilai_akhir'] as num?)?.toDouble() ?? 0.0,
          'grade': updatedNilai.first['grade'] as String? ?? mahasiswa['grade'] as String? ?? '',
        };
      } else {
        nilaiData = {
          'tugas': tugasRPlusTB, // Gunakan nilai R + TB sebagai nilai tugas
          'uts': mahasiswa['uts'],
          'uas': mahasiswa['uas'],
          'presensi': presensiPersen,
          'proses_kerja': mahasiswa['proses_kerja'],
          'hasil_kerja': mahasiswa['hasil_kerja'],
          'nilai_akhir': mahasiswa['nilai_akhir'],
          'grade': mahasiswa['grade'],
        };
      }
      
      result.add({
        'mahasiswa_id': mahasiswa['mahasiswa_id'],
        'nama': mahasiswa['nama'],
        'nim': mahasiswa['nim'],
        ...nilaiData,
        'jumlah_pertemuan': jumlahPertemuan,
        'jumlah_hadir': jumlahHadir,
      });
    }
    
    return result;
  }

  Future<void> updateNilaiUTS(int kelasId, int mahasiswaId, double nilai, {String? keterangan}) async {
    final db = await instance.database;

    // Cek apakah kolom keterangan_uts sudah ada dalam tabel
    bool keteranganUtsExists = false;
    try {
      await db.rawQuery("SELECT keterangan_uts FROM nilai_kelas LIMIT 1");
      keteranganUtsExists = true;
    } catch (e) {
      // print('Kolom keterangan_uts belum ada: $e');
      // Coba tambahkan kolom keterangan_uts
      try {
        await db.execute('ALTER TABLE nilai_kelas ADD COLUMN keterangan_uts TEXT');
        // print('Berhasil menambahkan kolom keterangan_uts');
        keteranganUtsExists = true;
      } catch (e) {
        // print('Gagal menambahkan kolom keterangan_uts: $e');
      }
    }

    // Check if record exists
    final existing = await db.query(
      'nilai_kelas',
      where: 'kelas_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, mahasiswaId],
    );

    if (existing.isNotEmpty) {
      // Update existing record
      final Map<String, Object?> updateData = {'uts': nilai};
      if (keteranganUtsExists && keterangan != null) {
        updateData['keterangan_uts'] = keterangan;
      }

      await db.update(
        'nilai_kelas',
        updateData,
        where: 'kelas_id = ? AND mahasiswa_id = ?',
        whereArgs: [kelasId, mahasiswaId],
      );
    } else {
      // Insert new record
      final Map<String, Object?> insertData = {
        'kelas_id': kelasId,
        'mahasiswa_id': mahasiswaId,
        'uts': nilai,
        'tugas': 0,
        'uas': 0,
        'presensi': 0,
        'proses_kerja': 0,
        'hasil_kerja': 0,
      };

      if (keteranganUtsExists && keterangan != null) {
        insertData['keterangan_uts'] = keterangan;
      }

      await db.insert('nilai_kelas', insertData);
    }  
  
    // Update nilai_akhir
    await _updateNilaiAkhir(kelasId, mahasiswaId);
  }

  Future<void> updateNilaiUAS(int kelasId, int mahasiswaId, double nilai, {String? keterangan}) async {
    final db = await instance.database;

    // Cek apakah kolom keterangan_uas sudah ada dalam tabel
    bool keteranganUasExists = false;
    try {
      await db.rawQuery("SELECT keterangan_uas FROM nilai_kelas LIMIT 1");
      keteranganUasExists = true;
    } catch (e) {
      // print('Kolom keterangan_uas belum ada: $e');
      // Coba tambahkan kolom keterangan_uas
      try {
        await db.execute('ALTER TABLE nilai_kelas ADD COLUMN keterangan_uas TEXT');
        // print('Berhasil menambahkan kolom keterangan_uas');
        keteranganUasExists = true;
      } catch (e) {
        // print('Gagal menambahkan kolom keterangan_uas: $e');
      }
    }

    // Check if record exists
    final existing = await db.query(
      'nilai_kelas',
      where: 'kelas_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, mahasiswaId],
    );
    
    if (existing.isNotEmpty) {
      // Update existing record
      final Map<String, Object?> updateData = {'uas': nilai};
      if (keteranganUasExists && keterangan != null) {
        updateData['keterangan_uas'] = keterangan;
      }
      
      await db.update(
        'nilai_kelas',
        updateData,
        where: 'kelas_id = ? AND mahasiswa_id = ?',
        whereArgs: [kelasId, mahasiswaId],
      );
    } else {
      // Insert new record
      final Map<String, Object?> insertData = {
        'kelas_id': kelasId,
        'mahasiswa_id': mahasiswaId,
        'uas': nilai,
        'tugas': 0,
        'uts': 0,
        'presensi': 0,
        'proses_kerja': 0,
        'hasil_kerja': 0,
      };
      
      if (keteranganUasExists && keterangan != null) {
        insertData['keterangan_uas'] = keterangan;
      }
      
      await db.insert('nilai_kelas', insertData);
    }
    
    await _updateNilaiAkhir(kelasId, mahasiswaId);
  }

  Future<void> updateNilaiProsesKerja(int kelasId, int mahasiswaId, double nilai, {String? keterangan}) async {
    final db = await instance.database;

    // Pastikan kolom proses_kerja ada
    await ensureProsesHasilKerjaColumns();

    // Check if record exists
    final existing = await db.query(
      'nilai_kelas',
      where: 'kelas_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, mahasiswaId],
    );
    
    if (existing.isNotEmpty) {
      // Update existing record
      await db.update(
        'nilai_kelas',
        {'proses_kerja': nilai},
        where: 'kelas_id = ? AND mahasiswa_id = ?',
        whereArgs: [kelasId, mahasiswaId],
      );
    } else {
      // Insert new record
      await db.insert('nilai_kelas', {
        'kelas_id': kelasId,
        'mahasiswa_id': mahasiswaId,
        'proses_kerja': nilai,
        'tugas': 0,
        'uts': 0,
        'uas': 0,
        'presensi': 0,
        'hasil_kerja': 0,
      });
    }
    
    await _updateNilaiAkhir(kelasId, mahasiswaId);
  }

  Future<void> updateNilaiHasilKerja(int kelasId, int mahasiswaId, double nilai, {String? keterangan}) async {
    final db = await instance.database;

    // Pastikan kolom hasil_kerja ada
    await ensureProsesHasilKerjaColumns();

    // Check if record exists
    final existing = await db.query(
      'nilai_kelas',
      where: 'kelas_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, mahasiswaId],
    );
    
    if (existing.isNotEmpty) {
      // Update existing record
      await db.update(
        'nilai_kelas',
        {'hasil_kerja': nilai},
        where: 'kelas_id = ? AND mahasiswa_id = ?',
        whereArgs: [kelasId, mahasiswaId],
      );
    } else {
      // Insert new record
      await db.insert('nilai_kelas', {
        'kelas_id': kelasId,
        'mahasiswa_id': mahasiswaId,
        'hasil_kerja': nilai,
        'tugas': 0,
        'uts': 0,
        'uas': 0,
        'presensi': 0,
        'proses_kerja': 0,
      });
    }
    
    await _updateNilaiAkhir(kelasId, mahasiswaId);
  }

  Future<void> updateNilaiKelas(int id, Map<String, dynamic> nilai) async {
    final db = await instance.database;
    
    await db.update(
      'nilai_kelas',
      nilai,
      where: 'id = ?',
      whereArgs: [id],
    );
    
    // Update nilai_akhir and grade if needed
    if (nilai.containsKey('tugas') || nilai.containsKey('uts') || 
        nilai.containsKey('uas') || nilai.containsKey('presensi') ||
        nilai.containsKey('proses_kerja') || nilai.containsKey('hasil_kerja')) {
      // Get the kelas_id and mahasiswa_id for this nilai record
      final nilaiData = await db.query(
        'nilai_kelas',
        columns: ['kelas_id', 'mahasiswa_id'],
        where: 'id = ?',
        whereArgs: [id],
      );
      
      if (nilaiData.isNotEmpty) {
        final kelasId = nilaiData.first['kelas_id'] as int;
        final mahasiswaId = nilaiData.first['mahasiswa_id'] as int;
        await _updateNilaiAkhir(kelasId, mahasiswaId);
      }
    }
  }
  
  Future<Map<String, dynamic>> getPresensiStatsKelas(int kelasId) async {
    final db = await instance.database;
    
    // Get total pertemuan count
    final pertemuanResult = await db.rawQuery(
      'SELECT COUNT(*) as total FROM pertemuan WHERE mata_kuliah_id = (SELECT mata_kuliah_id FROM kelas WHERE id = ?)',
      [kelasId],
    );
    final totalPertemuan = pertemuanResult.first['total'] as int? ?? 0;
    
    // Get mahasiswa count in class
    final mahasiswaResult = await db.rawQuery(
      'SELECT COUNT(*) as total FROM kelas_mahasiswa WHERE kelas_id = ?',
      [kelasId],
    );
    final totalMahasiswa = mahasiswaResult.first['total'] as int? ?? 0;
    
    // Get presensi stats - menggunakan tabel kehadiran_kelas dan menghitung berdasarkan kolom status
    final presensiResult = await db.rawQuery(
      '''
      SELECT 
        SUM(CASE WHEN status = 'hadir' OR (status IS NULL AND hadir = 1) THEN 1 ELSE 0 END) as hadir,
        SUM(CASE WHEN status = 'izin' THEN 1 ELSE 0 END) as izin,
        SUM(CASE WHEN status = 'sakit' THEN 1 ELSE 0 END) as sakit,
        SUM(CASE WHEN status = 'alpha' OR (status IS NULL AND hadir = 0) THEN 1 ELSE 0 END) as alpha
      FROM kehadiran_kelas
      WHERE kelas_id = ?
      ''',
      [kelasId],
    );
    
    // Calculate percentage
    final hadir = presensiResult.isNotEmpty ? (presensiResult.first['hadir'] as int? ?? 0) : 0;
    final izin = presensiResult.isNotEmpty ? (presensiResult.first['izin'] as int? ?? 0) : 0;
    final sakit = presensiResult.isNotEmpty ? (presensiResult.first['sakit'] as int? ?? 0) : 0;
    final alpha = presensiResult.isNotEmpty ? (presensiResult.first['alpha'] as int? ?? 0) : 0;
    
    // Total possible presensi (pertemuan * mahasiswa)
    final totalPossible = totalPertemuan * totalMahasiswa;
    
    final hadirPercent = totalPossible > 0 ? (hadir / totalPossible) * 100 : 0.0;
    final izinPercent = totalPossible > 0 ? (izin / totalPossible) * 100 : 0.0;
    final sakitPercent = totalPossible > 0 ? (sakit / totalPossible) * 100 : 0.0;
    final alphaPercent = totalPossible > 0 ? (alpha / totalPossible) * 100 : 0.0;
    
    return {
      'total_pertemuan': totalPertemuan,
      'total_mahasiswa': totalMahasiswa,
      'hadir': hadir,
      'izin': izin,
      'sakit': sakit,
      'alpha': alpha,
      'hadir_percent': hadirPercent,
      'izin_percent': izinPercent,
      'sakit_percent': sakitPercent,
      'alpha_percent': alphaPercent,
    };
  }
  
  // Mendapatkan semua data prodi
  Future<List<Map<String, dynamic>>> getAllProdi() async {
    final db = await instance.database;
    return await db.query('prodi', orderBy: 'nama');
  }
  
  // Mendapatkan angkatan berdasarkan prodi_id
  Future<List<Map<String, dynamic>>> getAngkatanByProdiId(int prodiId) async {
    final db = await instance.database;
    return await db.query(
      'angkatan',
      where: 'prodi_id = ?',
      whereArgs: [prodiId],
      orderBy: 'tahun DESC'
    );
  }
  
  // Menyimpan data mahasiswa baru
  Future<int> insertMahasiswa(Map<String, dynamic> data) async {
    final db = await instance.database;
    return await db.insert('mahasiswa', data);
  }
  
  // Mendapatkan data mahasiswa berdasarkan ID
  Future<Map<String, dynamic>> getMahasiswaById(int id) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> result = await db.rawQuery('''
      SELECT 
        m.*, 
        p.nama as nama_prodi, 
        a.tahun as tahun_angkatan
      FROM mahasiswa m
      LEFT JOIN prodi p ON m.prodi_id = p.id
      LEFT JOIN angkatan a ON m.angkatan_id = a.id
      WHERE m.id = ?
    ''', [id]);
    
    if (result.isEmpty) {
      throw Exception('Mahasiswa dengan ID $id tidak ditemukan');
    }
    
    return result.first;
  }
  
  // Mendapatkan bobot penilaian untuk kelas tertentu
  Future<Map<String, dynamic>?> getBobotPenilaianByKelas(int kelasId) async {
    final db = await instance.database;
    
    // Pastikan kolom skala_penilaian ada sebelum melakukan query
    await ensureSkalaPenilaianColumn();
    
    final result = await db.query(
      'bobot_penilaian',
      where: 'kelas_id = ?',
      whereArgs: [kelasId],
    );
    
    if (result.isEmpty) {
      return null;
    }
    
    // Tambahkan skala_penilaian ke data yang dikembalikan dengan nilai default 'ABCDE' jika null
    final skalaPenilaian = result.first['skala_penilaian'] as String? ?? 'ABCDE';
    
    return {
      'tugas': result.first['bobot_tugas'] as double,
      'uts': result.first['bobot_uts'] as double,
      'uas': result.first['bobot_uas'] as double,
      'presensi': result.first['bobot_presensi'] as double,
      'proses_kerja': (result.first['bobot_proses_kerja'] as double?) ?? 0.0,
      'hasil_kerja': (result.first['bobot_hasil_kerja'] as double?) ?? 0.0,
      'skala_penilaian': skalaPenilaian,
    };
  }
  
  // Memperbarui skala penilaian untuk kelas tertentu
  // Method untuk memastikan kolom skala_penilaian ada di tabel bobot_penilaian
  Future<void> ensureSkalaPenilaianColumn() async {
    if (_database == null) {
      print('Database not initialized yet, skipping ensureSkalaPenilaianColumn');
      return;
    }
    
    final db = _database!;
    
    try {
      print('Checking if skala_penilaian column exists in bobot_penilaian table...');
      
      // Cek apakah tabel bobot_penilaian ada
      final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='bobot_penilaian'");
      
      if (tables.isEmpty) {
        print('bobot_penilaian table does not exist, creating it...');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS bobot_penilaian (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kelas_id INTEGER UNIQUE,
            bobot_tugas REAL DEFAULT 5.0,
            bobot_uts REAL DEFAULT 15.0,
            bobot_uas REAL DEFAULT 20.0,
            bobot_presensi REAL DEFAULT 10.0,
            bobot_proses_kerja REAL DEFAULT 20.0,
            bobot_hasil_kerja REAL DEFAULT 30.0,
            skala_penilaian TEXT DEFAULT "ABCDE",
            FOREIGN KEY (kelas_id) REFERENCES kelas (id)
          )
        ''');
        print('bobot_penilaian table created successfully with skala_penilaian column');
        return;
      }
      
      // Cek apakah kolom skala_penilaian sudah ada di tabel bobot_penilaian
      final result = await db.rawQuery('PRAGMA table_info(bobot_penilaian)');
      bool hasSkalaPenilaianColumn = false;
      
      // Log semua kolom untuk debugging
      print('Columns in bobot_penilaian table:');
      for (var column in result) {
        print('Column: ${column['name']} (${column['type']})');
        if (column['name'] == 'skala_penilaian') {
          hasSkalaPenilaianColumn = true;
        }
      }
      
      // Jika kolom belum ada, tambahkan
      if (!hasSkalaPenilaianColumn) {
        print('Adding skala_penilaian column to bobot_penilaian table...');
        await db.execute('ALTER TABLE bobot_penilaian ADD COLUMN skala_penilaian TEXT DEFAULT "ABCDE"');
        print('skala_penilaian column added successfully');
        
        // Verifikasi bahwa kolom telah ditambahkan
        final verifyResult = await db.rawQuery('PRAGMA table_info(bobot_penilaian)');
        bool columnAdded = verifyResult.any((column) => column['name'] == 'skala_penilaian');
        
        if (columnAdded) {
          print('Verified: skala_penilaian column now exists');
        } else {
          print('WARNING: skala_penilaian column still does not exist after adding it');
        }
      } else {
        print('skala_penilaian column already exists');
      }
    } catch (e) {
      print('Error ensuring skala_penilaian column: $e');
      
      // Coba pendekatan alternatif jika terjadi error
      try {
        print('Trying alternative approach to ensure skala_penilaian column...');
        await db.execute('ALTER TABLE bobot_penilaian ADD COLUMN IF NOT EXISTS skala_penilaian TEXT DEFAULT "ABCDE"');
        print('Alternative approach completed');
      } catch (e2) {
        print('Alternative approach also failed: $e2');
      }
    }
  }

  Future<void> updateSkalaPenilaian(int kelasId, String skalaPenilaian) async {
    final db = await instance.database;
    
    // Pastikan kolom skala_penilaian ada sebelum melakukan update
    await ensureSkalaPenilaianColumn();
    
    // Periksa apakah nilai skalaPenilaian valid
    if (!['ABCDE', '1-100', '1.0-4.0'].contains(skalaPenilaian)) {
      throw Exception('Skala penilaian tidak valid. Pilihan yang tersedia: ABCDE, 1-100, 1.0-4.0');
    }
    
    // Periksa apakah bobot penilaian sudah ada untuk kelas ini
    final result = await db.query(
      'bobot_penilaian',
      where: 'kelas_id = ?',
      whereArgs: [kelasId],
    );
    
    if (result.isNotEmpty) {
      // Update skala penilaian jika bobot sudah ada
      await db.update(
        'bobot_penilaian',
        {'skala_penilaian': skalaPenilaian},
        where: 'kelas_id = ?',
        whereArgs: [kelasId],
      );
    } else {
      // Buat data bobot penilaian baru dengan skala yang dipilih
      await db.insert(
        'bobot_penilaian',
        {
          'kelas_id': kelasId,
          'bobot_tugas': 30.0,
          'bobot_uts': 20.0,
          'bobot_uas': 40.0,
          'bobot_presensi': 10.0,
          'bobot_proses_kerja': 0.0,
          'bobot_hasil_kerja': 0.0,
          'skala_penilaian': skalaPenilaian,
        },
      );
    }
    
    // Perbarui semua nilai untuk menerapkan skala penilaian baru
    final nilaiKelas = await db.query(
      'nilai_kelas',
      where: 'kelas_id = ?',
      whereArgs: [kelasId],
    );
    
    // Update nilai akhir untuk setiap mahasiswa di kelas dengan skala baru
    for (final nilai in nilaiKelas) {
      final mahasiswaId = nilai['mahasiswa_id'] as int;
      await _updateNilaiAkhir(kelasId, mahasiswaId);
    }
  }

  // Tambahkan method-method ini ke dalam class DatabaseHelper yang sudah ada

  // Method untuk mendapatkan data kehadiran mahasiswa berdasarkan kelas
  Future<Map<int, Map<String, dynamic>>> getKehadiranDataByKelas(int kelasId) async {
    final db = await database;
    
    // Query untuk mendapatkan data kehadiran setiap mahasiswa di kelas tersebut
    final result = await db.rawQuery('''
      SELECT 
        km.mahasiswa_id,
        m.nama as nama_mahasiswa,
        m.nim,
        COUNT(DISTINCT p.id) as total_pertemuan,
        COUNT(CASE WHEN kk.hadir = 1 THEN 1 END) as total_hadir,
        COUNT(CASE WHEN kk.hadir = 0 THEN 1 END) as total_tidak_hadir
      FROM kelas_mahasiswa km
      LEFT JOIN mahasiswa m ON m.id = km.mahasiswa_id
      LEFT JOIN pertemuan p ON p.mata_kuliah_id = (
        SELECT mata_kuliah_id FROM kelas WHERE id = ?
      )
      LEFT JOIN kehadiran_kelas kk ON kk.kelas_id = km.kelas_id 
        AND kk.mahasiswa_id = km.mahasiswa_id 
        AND kk.pertemuan_id = p.id
      WHERE km.kelas_id = ?
      GROUP BY km.mahasiswa_id, m.nama, m.nim
    ''', [kelasId, kelasId]);
    
    Map<int, Map<String, dynamic>> kehadiranData = {};
    
    for (var row in result) {
      final mahasiswaId = row['mahasiswa_id'] as int;
      final totalPertemuan = row['total_pertemuan'] as int;
      final totalHadir = row['total_hadir'] as int? ?? 0;
      final totalTidakHadir = row['total_tidak_hadir'] as int? ?? 0;
      
      // Hitung persentase kehadiran
      double persentaseKehadiran = 0.0;
      if (totalPertemuan > 0) {
        persentaseKehadiran = (totalHadir / totalPertemuan) * 100;
      }
      
      kehadiranData[mahasiswaId] = {
        'mahasiswa_id': mahasiswaId,
        'nama_mahasiswa': row['nama_mahasiswa'],
        'nim': row['nim'],
        'total_pertemuan': totalPertemuan,
        'total_hadir': totalHadir,
        'total_tidak_hadir': totalTidakHadir,
        'persentase_kehadiran': persentaseKehadiran,
      };
    }
    
    return kehadiranData;
  }

  // Method untuk mendapatkan total pertemuan dalam sebuah kelas
  Future<int> getTotalPertemuanByKelas(int kelasId) async {
    final db = await database;
    
    final result = await db.rawQuery('''
      SELECT COUNT(DISTINCT p.id) as total_pertemuan
      FROM pertemuan p
      INNER JOIN kelas k ON k.mata_kuliah_id = p.mata_kuliah_id
      WHERE k.id = ?
    ''', [kelasId]);
    
    return result.first['total_pertemuan'] as int? ?? 0;
  }

  // Method untuk mendapatkan kehadiran mahasiswa spesifik dalam kelas
  Future<Map<String, dynamic>> getKehadiranMahasiswaByKelas(int kelasId, int mahasiswaId) async {
    final db = await database;
    
    final result = await db.rawQuery('''
      SELECT 
        COUNT(DISTINCT p.id) as total_pertemuan,
        COUNT(CASE WHEN kk.hadir = 1 THEN 1 END) as total_hadir,
        COUNT(CASE WHEN kk.hadir = 0 THEN 1 END) as total_tidak_hadir
      FROM pertemuan p
      INNER JOIN kelas k ON k.mata_kuliah_id = p.mata_kuliah_id
      LEFT JOIN kehadiran_kelas kk ON kk.kelas_id = k.id 
        AND kk.mahasiswa_id = ? 
        AND kk.pertemuan_id = p.id
      WHERE k.id = ?
    ''', [mahasiswaId, kelasId]);
    
    if (result.isNotEmpty) {
      final row = result.first;
      final totalPertemuan = row['total_pertemuan'] as int;
      final totalHadir = row['total_hadir'] as int? ?? 0;
      final totalTidakHadir = row['total_tidak_hadir'] as int? ?? 0;
      
      double persentaseKehadiran = 0.0;
      if (totalPertemuan > 0) {
        persentaseKehadiran = (totalHadir / totalPertemuan) * 100;
      }
      
      return {
        'total_pertemuan': totalPertemuan,
        'total_hadir': totalHadir,
        'total_tidak_hadir': totalTidakHadir,
        'persentase_kehadiran': persentaseKehadiran,
      };
    }
    
    return {
      'total_pertemuan': 0,
      'total_hadir': 0,
      'total_tidak_hadir': 0,
      'persentase_kehadiran': 0.0,
    };
  }

  // Method untuk update atau insert kehadiran mahasiswa
  Future<int> insertOrUpdateKehadiranKelas({
    required int kelasId,
    required int pertemuanId,
    required int mahasiswaId,
    required bool hadir,
    String? status,
  }) async {
    final db = await database;
    
    // Cek apakah kehadiran sudah ada
    final existing = await db.query(
      'kehadiran_kelas',
      where: 'kelas_id = ? AND pertemuan_id = ? AND mahasiswa_id = ?',
      whereArgs: [kelasId, pertemuanId, mahasiswaId],
    );
    
    int result;
    if (existing.isNotEmpty) {
      // Update existing record
      result = await db.update(
        'kehadiran_kelas',
        {
          'hadir': hadir ? 1 : 0,
          'status': status,
        },
        where: 'kelas_id = ? AND pertemuan_id = ? AND mahasiswa_id = ?',
        whereArgs: [kelasId, pertemuanId, mahasiswaId],
      );
    } else {
      // Insert new record
      result = await db.insert('kehadiran_kelas', {
        'kelas_id': kelasId,
        'pertemuan_id': pertemuanId,
        'mahasiswa_id': mahasiswaId,
        'hadir': hadir ? 1 : 0,
        'status': status,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    
    // Update nilai presensi dan hitung ulang nilai akhir setelah mengubah kehadiran
    await _updatePresensiAndNilaiAkhir(kelasId, mahasiswaId);
    
    return result;
  }

  // Method untuk mendapatkan detail kehadiran per pertemuan
  Future<List<Map<String, dynamic>>> getDetailKehadiranKelas(int kelasId) async {
    final db = await database;
    
    final result = await db.rawQuery('''
      SELECT 
        p.id as pertemuan_id,
        p.pertemuan_ke,
        p.tanggal,
        p.materi,
        m.id as mahasiswa_id,
        m.nama as nama_mahasiswa,
        m.nim,
        COALESCE(kk.hadir, 0) as hadir,
        kk.status
      FROM pertemuan p
      INNER JOIN kelas k ON k.mata_kuliah_id = p.mata_kuliah_id
      CROSS JOIN kelas_mahasiswa km
      INNER JOIN mahasiswa m ON m.id = km.mahasiswa_id
      LEFT JOIN kehadiran_kelas kk ON kk.kelas_id = k.id 
        AND kk.pertemuan_id = p.id 
        AND kk.mahasiswa_id = m.id
      WHERE k.id = ? AND km.kelas_id = ?
      ORDER BY p.pertemuan_ke, m.nama
    ''', [kelasId, kelasId]);
    
    return result;
  }

  // Methods untuk Dokumentasi Kelas
  Future<int> insertDokumentasiKelas(Map<String, dynamic> dokumentasi) async {
    final db = await database;
    return await db.insert('dokumentasi_kelas', dokumentasi);
  }

  Future<List<Map<String, dynamic>>> getDokumentasiKelas(int kelasId, {int? pertemuanId}) async {
    final db = await database;
    
    String whereClause = 'kelas_id = ?';
    List<dynamic> whereArgs = [kelasId];
    
    if (pertemuanId != null) {
      whereClause += ' AND pertemuan_id = ?';
      whereArgs.add(pertemuanId);
    }
    
    return await db.query(
      'dokumentasi_kelas',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'tanggal_dibuat DESC',
    );
  }

  Future<Map<String, dynamic>?> getDokumentasiKelasById(int id) async {
    final db = await database;
    final result = await db.query(
      'dokumentasi_kelas',
      where: 'id = ?',
      whereArgs: [id],
    );
    return result.isNotEmpty ? result.first : null;
  }

  Future<int> updateDokumentasiKelas(int id, Map<String, dynamic> dokumentasi) async {
    final db = await database;
    return await db.update(
      'dokumentasi_kelas',
      dokumentasi,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteDokumentasiKelas(int id) async {
    final db = await database;
    return await db.delete(
      'dokumentasi_kelas',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Methods untuk Catatan Terjadwal
  Future<int> insertCatatanTerjadwal(Map<String, dynamic> catatan) async {
    final db = await database;
    catatan['created_at'] = DateTime.now().toIso8601String();
    return await db.insert('catatan_terjadwal', catatan);
  }

  Future<List<Map<String, dynamic>>> getAllCatatanTerjadwal() async {
    final db = await database;
    return await db.query(
      'catatan_terjadwal',
      orderBy: 'created_at DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getCatatanTerjadwalByKategori(String kategori) async {
    final db = await database;
    return await db.query(
      'catatan_terjadwal',
      where: 'kategori = ?',
      whereArgs: [kategori],
      orderBy: 'created_at DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getCatatanTerjadwalByTanggal(String tanggal) async {
    final db = await database;
    return await db.query(
      'catatan_terjadwal',
      where: 'tanggal = ?',
      whereArgs: [tanggal],
      orderBy: 'waktu_pengingat ASC',
    );
  }

  Future<List<Map<String, dynamic>>> getCatatanTerjadwalBelumSelesai() async {
    final db = await database;
    return await db.query(
      'catatan_terjadwal',
      where: 'is_selesai = 0',
      orderBy: 'tanggal ASC, waktu_pengingat ASC',
    );
  }

  Future<List<Map<String, dynamic>>> getCatatanTerjadwalHariIni() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().split('T')[0];
    return await db.query(
      'catatan_terjadwal',
      where: 'tanggal = ? AND is_selesai = 0',
      whereArgs: [today],
      orderBy: 'waktu_pengingat ASC',
    );
  }

  Future<Map<String, dynamic>?> getCatatanTerjadwalById(int id) async {
    final db = await database;
    final result = await db.query(
      'catatan_terjadwal',
      where: 'id = ?',
      whereArgs: [id],
    );
    return result.isNotEmpty ? result.first : null;
  }

  Future<int> updateCatatanTerjadwal(int id, Map<String, dynamic> catatan) async {
    final db = await database;
    catatan['updated_at'] = DateTime.now().toIso8601String();
    return await db.update(
      'catatan_terjadwal',
      catatan,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> toggleSelesaiCatatanTerjadwal(int id) async {
    final db = await database;
    final catatan = await getCatatanTerjadwalById(id);
    if (catatan != null) {
      final isSelesai = catatan['is_selesai'] == 1 ? 0 : 1;
      return await db.update(
        'catatan_terjadwal',
        {
          'is_selesai': isSelesai,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    return 0;
  }

  Future<int> deleteCatatanTerjadwal(int id) async {
    final db = await database;
    return await db.delete(
      'catatan_terjadwal',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<String>> getKategoriCatatanTerjadwal() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT DISTINCT kategori FROM catatan_terjadwal ORDER BY kategori'
    );
    return result.map((row) => row['kategori'] as String).toList();
  }

  Future<Map<String, int>> getStatistikCatatanTerjadwal() async {
    final db = await database;
    
    final totalResult = await db.rawQuery('SELECT COUNT(*) as total FROM catatan_terjadwal');
    final selesaiResult = await db.rawQuery('SELECT COUNT(*) as selesai FROM catatan_terjadwal WHERE is_selesai = 1');
    final belumSelesaiResult = await db.rawQuery('SELECT COUNT(*) as belum_selesai FROM catatan_terjadwal WHERE is_selesai = 0');
    
    final today = DateTime.now().toIso8601String().split('T')[0];
    final hariIniResult = await db.rawQuery('SELECT COUNT(*) as hari_ini FROM catatan_terjadwal WHERE tanggal = ? AND is_selesai = 0', [today]);
    
    return {
      'total': totalResult.first['total'] as int,
      'selesai': selesaiResult.first['selesai'] as int,
      'belum_selesai': belumSelesaiResult.first['belum_selesai'] as int,
      'hari_ini': hariIniResult.first['hari_ini'] as int,
    };
  }

  // Methods untuk Looping Catatan Terjadwal
  Future<void> generateLoopingCatatan() async {
    final db = await database;
    final today = DateTime.now();
    
    // Ambil semua catatan yang memiliki looping aktif
    final loopingCatatan = await db.query(
      'catatan_terjadwal',
      where: 'is_looping = 1 AND (loop_end_date IS NULL OR loop_end_date >= ?)',
      whereArgs: [today.toIso8601String().split('T')[0]],
    );
    
    for (var catatan in loopingCatatan) {
      await _generateNextLoopInstance(catatan, today);
    }
  }
  
  Future<void> _generateNextLoopInstance(Map<String, dynamic> parentCatatan, DateTime currentDate) async {
    final db = await database;
    final loopType = parentCatatan['loop_type'] as String?;
    final loopDays = parentCatatan['loop_days'] as String?;
    final parentTanggal = parentCatatan['tanggal'] as String?;
    
    if (loopType == null || parentTanggal == null) return;
    
    DateTime nextDate;
    final parentDate = DateTime.parse(parentTanggal);
    
    switch (loopType) {
      case 'daily':
        nextDate = parentDate.add(const Duration(days: 1));
        break;
      case 'weekly':
        if (loopDays != null && loopDays.isNotEmpty) {
          // Parse selected days (JSON array of weekday numbers)
          final selectedDays = loopDays.split(',').map((e) => int.parse(e.trim())).toList();
          nextDate = _getNextWeeklyDate(parentDate, selectedDays, currentDate);
        } else {
          nextDate = parentDate.add(const Duration(days: 7));
        }
        break;
      case 'monthly':
        nextDate = DateTime(parentDate.year, parentDate.month + 1, parentDate.day);
        break;
      default:
        return;
    }
    
    // Cek apakah sudah ada catatan untuk tanggal tersebut
    final existing = await db.query(
      'catatan_terjadwal',
      where: 'parent_id = ? AND tanggal = ?',
      whereArgs: [parentCatatan['id'], nextDate.toIso8601String().split('T')[0]],
    );
    
    if (existing.isEmpty && nextDate.isBefore(currentDate.add(const Duration(days: 30)))) {
      // Generate catatan baru untuk tanggal berikutnya
      await db.insert('catatan_terjadwal', {
        'judul': parentCatatan['judul'],
        'isi': parentCatatan['isi'],
        'kategori': parentCatatan['kategori'],
        'tanggal': nextDate.toIso8601String().split('T')[0],
        'waktu_pengingat': parentCatatan['waktu_pengingat'],
        'is_selesai': 0,
        'created_at': DateTime.now().toIso8601String(),
        'is_looping': 0, // Catatan yang di-generate bukan looping
        'parent_id': parentCatatan['id'],
      });
    }
  }
  
  DateTime _getNextWeeklyDate(DateTime startDate, List<int> selectedDays, DateTime currentDate) {
    // selectedDays: 1=Monday, 2=Tuesday, ..., 7=Sunday
    DateTime nextDate = startDate;
    
    while (nextDate.isBefore(currentDate) || !selectedDays.contains(nextDate.weekday)) {
      nextDate = nextDate.add(const Duration(days: 1));
    }
    
    return nextDate;
  }
  
  Future<List<Map<String, dynamic>>> getCatatanTerjadwalWithoutGenerated() async {
    final db = await database;
    return await db.query(
      'catatan_terjadwal',
      where: 'parent_id IS NULL',
      orderBy: 'created_at DESC',
    );
  }
  
  Future<int> deleteCatatanTerjadwalWithChildren(int id) async {
    final db = await database;
    
    // Hapus semua catatan anak yang di-generate
    await db.delete(
      'catatan_terjadwal',
      where: 'parent_id = ?',
      whereArgs: [id],
    );
    
    // Hapus catatan induk
    return await db.delete(
      'catatan_terjadwal',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  // ==================== KRITERIA PENILAIAN METHODS ====================
  
  // Create
  Future<int> insertKriteriaPenilaian(Map<String, dynamic> kriteria) async {
    final db = await database;
    kriteria['created_at'] = DateTime.now().toIso8601String();
    return await db.insert('kriteria_penilaian', kriteria);
  }
  
  // Read
  Future<List<Map<String, dynamic>>> getAllKriteriaPenilaian() async {
    final db = await database;
    return await db.query(
      'kriteria_penilaian',
      orderBy: 'nama ASC',
    );
  }
  
  Future<Map<String, dynamic>?> getKriteriaPenilaianById(int id) async {
    final db = await database;
    final result = await db.query(
      'kriteria_penilaian',
      where: 'id = ?',
      whereArgs: [id],
    );
    return result.isNotEmpty ? result.first : null;
  }
  
  // Update
  Future<int> updateKriteriaPenilaian(int id, Map<String, dynamic> kriteria) async {
    final db = await database;
    return await db.update(
      'kriteria_penilaian',
      kriteria,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  // Delete
  Future<int> deleteKriteriaPenilaian(int id) async {
    final db = await database;
    // Hapus juga semua penilaian yang menggunakan kriteria ini
    await db.delete(
      'penilaian_penguji',
      where: 'kriteria_penilaian_id = ?',
      whereArgs: [id],
    );
    return await db.delete(
      'kriteria_penilaian',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  // ==================== PENILAIAN PENGUJI METHODS ====================
  
  // Create
  Future<int> insertPenilaianPenguji(Map<String, dynamic> penilaian) async {
    final db = await database;
    penilaian['created_at'] = DateTime.now().toIso8601String();
    return await db.insert('penilaian_penguji', penilaian);
  }
  
  // Read
  Future<List<Map<String, dynamic>>> getPenilaianPengujiByBimbingan(int bimbinganId, {String? tahapan}) async {
    final db = await database;
    if (tahapan != null) {
      return await db.rawQuery('''
        SELECT pp.*, kp.nama as nama_kriteria, kp.bobot as bobot_kriteria
        FROM penilaian_penguji pp
        JOIN kriteria_penilaian kp ON pp.kriteria_penilaian_id = kp.id
        WHERE pp.bimbingan_skripsi_id = ? AND pp.tahapan = ?
        ORDER BY kp.nama ASC
      ''', [bimbinganId, tahapan]);
    } else {
      return await db.rawQuery('''
        SELECT pp.*, kp.nama as nama_kriteria, kp.bobot as bobot_kriteria
        FROM penilaian_penguji pp
        JOIN kriteria_penilaian kp ON pp.kriteria_penilaian_id = kp.id
        WHERE pp.bimbingan_skripsi_id = ?
        ORDER BY kp.nama ASC
      ''', [bimbinganId]);
    }
  }
  
  Future<Map<String, dynamic>?> getPenilaianPengujiById(int id) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT pp.*, kp.nama as nama_kriteria, kp.bobot as bobot_kriteria
      FROM penilaian_penguji pp
      JOIN kriteria_penilaian kp ON pp.kriteria_penilaian_id = kp.id
      WHERE pp.id = ?
    ''', [id]);
    return result.isNotEmpty ? result.first : null;
  }
  
  // Update
  Future<int> updatePenilaianPenguji(int id, Map<String, dynamic> penilaian) async {
    final db = await database;
    return await db.update(
      'penilaian_penguji',
      penilaian,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  // Delete
  Future<int> deletePenilaianPenguji(int id) async {
    final db = await database;
    return await db.delete(
      'penilaian_penguji',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  // Delete all penilaian for a bimbingan
  Future<int> deletePenilaianPengujiByBimbingan(int bimbinganId) async {
    final db = await database;
    return await db.delete(
      'penilaian_penguji',
      where: 'bimbingan_skripsi_id = ?',
      whereArgs: [bimbinganId],
    );
  }
  
  // Calculate final score
  Future<Map<String, dynamic>> calculateFinalScore(int bimbinganId, {String? tahapan}) async {
    final db = await database;
    List<Map<String, dynamic>> result;
    
    if (tahapan != null) {
      result = await db.rawQuery('''
        SELECT 
          SUM(pp.nilai * kp.bobot / 100) as nilai_akhir,
          SUM(kp.bobot) as total_bobot,
          COUNT(*) as jumlah_kriteria
        FROM penilaian_penguji pp
        JOIN kriteria_penilaian kp ON pp.kriteria_penilaian_id = kp.id
        WHERE pp.bimbingan_skripsi_id = ? AND pp.tahapan = ?
      ''', [bimbinganId, tahapan]);
    } else {
      result = await db.rawQuery('''
        SELECT 
          SUM(pp.nilai * kp.bobot / 100) as nilai_akhir,
          SUM(kp.bobot) as total_bobot,
          COUNT(*) as jumlah_kriteria
        FROM penilaian_penguji pp
        JOIN kriteria_penilaian kp ON pp.kriteria_penilaian_id = kp.id
        WHERE pp.bimbingan_skripsi_id = ?
      ''', [bimbinganId]);
    }
    
    if (result.isNotEmpty && result.first['nilai_akhir'] != null) {
      final nilaiAkhir = result.first['nilai_akhir'] as double;
      final totalBobot = result.first['total_bobot'] as double;
      final jumlahKriteria = result.first['jumlah_kriteria'] as int;
      
      // Normalize jika total bobot tidak 100%
      final nilaiNormalized = totalBobot > 0 ? (nilaiAkhir * 100 / totalBobot) : 0.0;
      
      String grade = 'E';
      if (nilaiNormalized >= 80) grade = 'A';
      else if (nilaiNormalized >= 75) grade = 'AB';
      else if (nilaiNormalized >= 70) grade = 'B';
      else if (nilaiNormalized >= 65) grade = 'BC';
      else if (nilaiNormalized >= 60) grade = 'C';
      else if (nilaiNormalized >= 55) grade = 'CD';
      else if (nilaiNormalized >= 40) grade = 'D';
      
      return {
        'nilai_akhir': nilaiNormalized,
        'grade': grade,
        'total_bobot': totalBobot,
        'jumlah_kriteria': jumlahKriteria,
      };
    }
    
    return {
      'nilai_akhir': 0.0,
      'grade': 'E',
      'total_bobot': 0.0,
      'jumlah_kriteria': 0,
    };
  }
  
  // Batch insert/update penilaian
  Future<void> savePenilaianPenguji(int bimbinganId, List<Map<String, dynamic>> penilaianList, {String? tahapan}) async {
    final db = await database;
    
    await db.transaction((txn) async {
      // Hapus penilaian lama untuk tahapan tertentu
      if (tahapan != null) {
        await txn.delete(
          'penilaian_penguji',
          where: 'bimbingan_skripsi_id = ? AND tahapan = ?',
          whereArgs: [bimbinganId, tahapan],
        );
      } else {
        await txn.delete(
          'penilaian_penguji',
          where: 'bimbingan_skripsi_id = ?',
          whereArgs: [bimbinganId],
        );
      }
      
      // Insert penilaian baru
      for (var penilaian in penilaianList) {
        penilaian['bimbingan_skripsi_id'] = bimbinganId;
        if (tahapan != null) {
          penilaian['tahapan'] = tahapan;
        }
        penilaian['created_at'] = DateTime.now().toIso8601String();
        await txn.insert('penilaian_penguji', penilaian);
      }
    });
  }
  
  // Method untuk memastikan kolom kategori ada di tabel tugas_kelas
  // Versi yang dimodifikasi untuk menghindari rekursi
  Future<void> ensureKategoriColumnSafe() async {
    // Gunakan _database langsung untuk menghindari rekursi
    if (_database == null) {
      print('Database not initialized yet, skipping ensureKategoriColumn');
      return;
    }
    
    final db = _database!;
    
    try {
      print('Checking if kategori column exists in tugas_kelas table (safe method)...');
      // Cek apakah tabel tugas_kelas ada
      final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='tugas_kelas'");
      
      if (tables.isEmpty) {
        print('tugas_kelas table does not exist, creating it...');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS tugas_kelas(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            id_kelas INTEGER,
            judul TEXT,
            deskripsi TEXT,
            deadline TEXT,
            file_path TEXT,
            file_pdf TEXT,
            kategori TEXT DEFAULT "Tugas Biasa",
            FOREIGN KEY (id_kelas) REFERENCES kelas(id) ON DELETE CASCADE
          )
        ''');
        print('tugas_kelas table created successfully');
        return;
      }
      
      // Cek apakah kolom kategori sudah ada di tabel tugas_kelas
      final result = await db.rawQuery('PRAGMA table_info(tugas_kelas)');
      bool hasKategoriColumn = false;
      
      // Log semua kolom untuk debugging
      print('Columns in tugas_kelas table:');
      for (var column in result) {
        print('Column: ${column['name']} (${column['type']})');
        if (column['name'] == 'kategori') {
          hasKategoriColumn = true;
        }
      }
      
      // Jika kolom belum ada, tambahkan
      if (!hasKategoriColumn) {
        print('Adding kategori column to tugas_kelas table...');
        await db.execute('ALTER TABLE tugas_kelas ADD COLUMN kategori TEXT DEFAULT "Tugas Biasa"');
        print('kategori column added successfully');
        
        // Verifikasi bahwa kolom telah ditambahkan
        final verifyResult = await db.rawQuery('PRAGMA table_info(tugas_kelas)');
        bool columnAdded = verifyResult.any((column) => column['name'] == 'kategori');
        
        if (columnAdded) {
          print('Verified: kategori column now exists');
        } else {
          print('WARNING: kategori column still does not exist after adding it');
        }
      } else {
        print('kategori column already exists');
      }
    } catch (e) {
      print('Error ensuring kategori column: $e');
      
      // Coba pendekatan alternatif jika terjadi error
      try {
        print('Trying alternative approach to ensure kategori column...');
        await db.execute('ALTER TABLE tugas_kelas ADD COLUMN IF NOT EXISTS kategori TEXT DEFAULT "Tugas Biasa"');
        print('Alternative approach completed');
      } catch (e2) {
        print('Alternative approach also failed: $e2');
      }
    }
  }
  
  // Method untuk memastikan kolom tahapan ada di tabel penilaian_penguji
  Future<void> ensureTahapanColumn() async {
    if (_database == null) {
      print('Database not initialized yet, skipping ensureTahapanColumn');
      return;
    }
    
    final db = _database!;
    
    try {
      print('Checking if tahapan column exists in penilaian_penguji table...');
      
      // Cek apakah tabel penilaian_penguji ada
      final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='penilaian_penguji'");
      
      if (tables.isEmpty) {
        print('penilaian_penguji table does not exist, creating it...');
        await db.execute('''
          CREATE TABLE penilaian_penguji (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            bimbingan_skripsi_id INTEGER,
            kriteria_penilaian_id INTEGER,
            nilai REAL NOT NULL,
            catatan TEXT,
            tahapan TEXT DEFAULT "Seminar",
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (bimbingan_skripsi_id) REFERENCES bimbingan_skripsi (id),
            FOREIGN KEY (kriteria_penilaian_id) REFERENCES kriteria_penilaian (id)
          )
        ''');
        print('penilaian_penguji table created successfully with tahapan column');
        return;
      }
      
      // Cek apakah kolom tahapan sudah ada di tabel penilaian_penguji
      final result = await db.rawQuery('PRAGMA table_info(penilaian_penguji)');
      bool hasTahapanColumn = false;
      
      // Log semua kolom untuk debugging
      print('Columns in penilaian_penguji table:');
      for (var column in result) {
        print('Column: ${column['name']} (${column['type']})');
        if (column['name'] == 'tahapan') {
          hasTahapanColumn = true;
        }
      }
      
      // Jika kolom belum ada, tambahkan
      if (!hasTahapanColumn) {
        print('Adding tahapan column to penilaian_penguji table...');
        await db.execute('ALTER TABLE penilaian_penguji ADD COLUMN tahapan TEXT DEFAULT "Seminar"');
        print('tahapan column added successfully');
        
        // Verifikasi bahwa kolom telah ditambahkan
        final verifyResult = await db.rawQuery('PRAGMA table_info(penilaian_penguji)');
        bool columnAdded = verifyResult.any((column) => column['name'] == 'tahapan');
        
        if (columnAdded) {
          print('Verified: tahapan column now exists');
        } else {
          print('WARNING: tahapan column still does not exist after adding it');
        }
      } else {
        print('tahapan column already exists');
      }
    } catch (e) {
      print('Error ensuring tahapan column: $e');
      
      // Coba pendekatan alternatif jika terjadi error
      try {
        print('Trying alternative approach to ensure tahapan column...');
        await db.execute('ALTER TABLE penilaian_penguji ADD COLUMN IF NOT EXISTS tahapan TEXT DEFAULT "Seminar"');
        print('Alternative approach completed');
      } catch (e2) {
        print('Alternative approach also failed: $e2');
      }
    }
  }

  // CRUD operations for Revisi
  Future<int> insertRevisi(Map<String, dynamic> revisi) async {
    final db = await database;
    revisi['created_at'] = DateTime.now().toIso8601String();
    revisi['updated_at'] = DateTime.now().toIso8601String();
    return await db.insert('revisi', revisi);
  }

  Future<List<Map<String, dynamic>>> getRevisiByBimbingan(int bimbinganId) async {
    final db = await database;
    return await db.query(
      'revisi',
      where: 'bimbingan_id = ?',
      whereArgs: [bimbinganId],
      orderBy: 'created_at DESC',
    );
  }

  Future<int> updateRevisi(int id, Map<String, dynamic> revisi) async {
    final db = await database;
    revisi['updated_at'] = DateTime.now().toIso8601String();
    return await db.update(
      'revisi',
      revisi,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteRevisi(int id) async {
    final db = await database;
    return await db.delete(
      'revisi',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Method untuk memastikan tabel revisi ada
  Future<void> ensureRevisiTable() async {
    if (_database == null) {
      print('Database not initialized yet, skipping ensureRevisiTable');
      return;
    }
    
    final db = _database!;
    
    try {
      print('Checking if revisi table exists...');
      
      // Cek apakah tabel revisi ada
      final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='revisi'");
      
      if (tables.isEmpty) {
        print('revisi table does not exist, creating it...');
        await db.execute('''
          CREATE TABLE revisi (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            bimbingan_id INTEGER NOT NULL,
            bab INTEGER NOT NULL,
            deskripsi_revisi TEXT NOT NULL,
            is_sudah_revisi INTEGER DEFAULT 0,
            tanggal_mulai TEXT NOT NULL,
            tanggal_akhir TEXT,
            tahapan TEXT,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (bimbingan_id) REFERENCES bimbingan_skripsi (id) ON DELETE CASCADE
          )
        ''');
        print('revisi table created successfully');
      } else {
        print('revisi table already exists');
      }
    } catch (e) {
      print('Error ensuring revisi table: $e');
    }
  }

  // Method untuk memastikan kolom tanggal seminar dan sidang ada
  Future<void> ensureTanggalSeminarSidangColumns() async {
    if (_database == null) {
      print('Database not initialized yet, skipping ensureTanggalSeminarSidangColumns');
      return;
    }
    
    final db = _database!;
    
    try {
      print('Checking if tanggal_seminar and tanggal_sidang columns exist...');
      
      // Cek struktur tabel bimbingan_skripsi
      final columns = await db.rawQuery('PRAGMA table_info(bimbingan_skripsi)');
      final columnNames = columns.map((col) => col['name'] as String).toList();
      
      // Tambah kolom tanggal_seminar jika belum ada
      if (!columnNames.contains('tanggal_seminar')) {
        print('Adding tanggal_seminar column to bimbingan_skripsi table...');
        await db.execute('ALTER TABLE bimbingan_skripsi ADD COLUMN tanggal_seminar TEXT');
        print('tanggal_seminar column added successfully');
      } else {
        print('tanggal_seminar column already exists');
      }
      
      // Tambah kolom tanggal_sidang jika belum ada
      if (!columnNames.contains('tanggal_sidang')) {
        print('Adding tanggal_sidang column to bimbingan_skripsi table...');
        await db.execute('ALTER TABLE bimbingan_skripsi ADD COLUMN tanggal_sidang TEXT');
        print('tanggal_sidang column added successfully');
      } else {
        print('tanggal_sidang column already exists');
      }
    } catch (e) {
      print('Error ensuring tanggal seminar sidang columns: $e');
    }
  }

  // Method untuk memastikan semua kolom dan tabel yang diperlukan
  // Dipanggil setelah database diinisialisasi
  Future<void> ensureAllRequiredColumns() async {
    try {
      // Pastikan database sudah diinisialisasi
      if (_database == null) {
        await database;
      }
      
      // Pastikan kolom kategori ada di tabel tugas_kelas
      await ensureKategoriColumnSafe();
      
      // Pastikan kolom skala_penilaian ada di tabel bobot_penilaian
      await ensureSkalaPenilaianColumn();
      
      // Pastikan kolom tahapan ada di tabel penilaian_penguji
      await ensureTahapanColumn();
      
      // Pastikan tabel revisi ada
      await ensureRevisiTable();
      
      // Pastikan kolom tanggal seminar dan sidang ada
      await ensureTanggalSeminarSidangColumns();
      
      print('All required columns ensured');
    } catch (e) {
      print('Error ensuring required columns: $e');
    }
  }
}
