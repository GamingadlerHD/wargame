import { Module } from '@nestjs/common';
import { GameController } from './game.controller';
import { GameService } from './game.service';
import { TypeOrmModule } from '@nestjs/typeorm/dist/typeorm.module';
import { User } from 'src/users/entities/user.entity';
import { Territory } from 'src/entities/territory.entity';
import { Player } from 'src/entities/player.entity';
import { Game } from 'src/entities/game.entity';
import { Mode } from 'src/entities/mode.entity';

@Module({
  controllers: [GameController],
  providers: [GameService],
  imports: [TypeOrmModule.forFeature([User, Mode, Game, Player, Territory])],
})
export class GameModule {}
