import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { AppController } from './app.controller';
import { AppService } from './app.service';
import { UsersModule } from './users/users.module';
import { AuthModule } from './auth/auth.module';
import { User } from './users/entities/user.entity';
import { GameModule } from './game/game.module';
import { FilesController } from './files/files.controller';
import { Territory } from './entities/territory.entity';
import { Game } from './entities/game.entity';
import { Player } from './entities/player.entity';
import { Mode } from './entities/mode.entity';
import { Country } from './entities/country.entity';
import { TerritoryModule } from './territory/territory.module';
import { TroopModule } from './troop/troop.module';
import { TroopBuildDetails } from './entities/troopBuildDetails.entity';
import { Troop } from './entities/troop.entity';
import { Task } from './entities/task.entity';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      envFilePath: '.env',
    }),
    TypeOrmModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        type: 'mariadb',
        host: config.get('DB_HOST', 'localhost'),
        port: config.get<number>('DB_PORT', 3306),
        username: config.get('DB_USER', 'user'),
        password: config.get('DB_PASSWORD', 'password'),
        database: config.get('DB_NAME', 'mydb'),
        entities: [
          User,
          Territory,
          Game,
          Player,
          Mode,
          Country,
          TroopBuildDetails,
          Troop,
          Task,
        ],
        synchronize: config.get('NODE_ENV') !== 'production',
      }),
    }),
    UsersModule,
    AuthModule,
    GameModule,
    TerritoryModule,
    TroopModule,
  ],
  controllers: [AppController, FilesController],
  providers: [AppService],
})
export class AppModule {}
