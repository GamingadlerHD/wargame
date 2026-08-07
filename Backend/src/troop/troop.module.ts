import { Module } from '@nestjs/common';
import { TroopController } from './troop.controller';
import { TroopService } from './troop.service';
import { TypeOrmModule } from '@nestjs/typeorm/dist/typeorm.module';
import { User } from 'src/users/entities/user.entity';
import { Mode } from 'src/entities/mode.entity';
import { Game } from 'src/entities/game.entity';
import { Player } from 'src/entities/player.entity';
import { Territory } from 'src/entities/territory.entity';
import { Country } from 'src/entities/country.entity';
import { Troop } from 'src/entities/troop.entity';
import { TroopBuildDetails } from 'src/entities/troopBuildDetails.entity';
import { Task } from 'src/entities/task.entity';

@Module({
  controllers: [TroopController],
  providers: [TroopService],
  imports: [
    TypeOrmModule.forFeature([
      User,
      Mode,
      Game,
      Player,
      Territory,
      Country,
      Troop,
      TroopBuildDetails,
      Task,
    ]),
  ],
})
export class TroopModule {}
