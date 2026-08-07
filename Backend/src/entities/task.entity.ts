import {
  Column,
  Entity,
  JoinColumn,
  ManyToOne,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Player } from './player.entity';
import { Territory } from './territory.entity';
import { Game } from './game.entity';
import { TroopBuildDetails } from './troopBuildDetails.entity';

@Entity('tasks')
export class Task {
  @PrimaryGeneratedColumn()
  id: number;

  @ManyToOne(() => Game, (game) => game.tasks)
  @JoinColumn({ name: 'gameId' })
  game: Game;

  @Column()
  gameId: number;

  @ManyToOne(() => Player, (player) => player.troops)
  @JoinColumn({ name: 'playerId' })
  player: Player;

  @Column()
  playerId: number;

  @ManyToOne(() => Territory, (territory) => territory.troops)
  @JoinColumn({ name: 'territoryId' })
  territory: Territory;

  @Column()
  territoryId: number;

  @ManyToOne(() => TroopBuildDetails)
  @JoinColumn({ name: 'troopBuildDetailsId' })
  troopBuildDetails: TroopBuildDetails;

  @Column()
  troopBuildDetailsId: number;

  @Column()
  finishTime: Date;
}
