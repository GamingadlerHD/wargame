import {
  Column,
  Entity,
  JoinColumn,
  ManyToOne,
  OneToMany,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Game } from './game.entity';
import { Player } from './player.entity';
import { Troop } from './troop.entity';

@Entity('territories')
export class Territory {
  @PrimaryGeneratedColumn()
  id: number;

  @Column()
  jsonPoligonId: string;

  @Column()
  defaultOwnerCountry: string;

  @ManyToOne(() => Game, (game) => game.territories)
  @JoinColumn({ name: 'gameId' })
  game: Game;

  @Column()
  gameId: number;

  // The owner is only set when it differs from the default owner defined in the geojson file.
  @ManyToOne(() => Player, (player) => player.territories, {
    nullable: true,
  })
  @JoinColumn({ name: 'ownerId' })
  owner: Player | null;

  @Column({ nullable: true })
  ownerId: number | null;

  @OneToMany(() => Troop, (troop) => troop.player)
  troops: Troop[];
}
