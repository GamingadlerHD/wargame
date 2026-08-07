import {
  Column,
  Entity,
  JoinColumn,
  ManyToOne,
  OneToOne,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Player } from './player.entity';
import { Territory } from './territory.entity';
import { TroopBuildDetails } from './troopBuildDetails.entity';

@Entity('troops')
export class Troop {
  @PrimaryGeneratedColumn()
  id: number;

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

  @OneToOne(() => TroopBuildDetails, (details) => details.entity, {
    cascade: true,
  })
  @JoinColumn({ name: 'buildDetailsId' })
  buildDetails: TroopBuildDetails;

  @Column()
  buildDetailsId: number;
}
