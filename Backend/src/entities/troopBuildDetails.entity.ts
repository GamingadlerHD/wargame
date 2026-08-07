import {
  Column,
  Entity,
  JoinColumn,
  ManyToMany,
  ManyToOne,
  OneToMany,
  OneToOne,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Troop } from './troop.entity';
import { Mode } from './mode.entity';

@Entity('troopBuildDetails')
export class TroopBuildDetails {
  @PrimaryGeneratedColumn()
  id: number;

  @ManyToMany(() => Mode, (mode) => mode.availableTroops)
  availableModes: Mode[];

  @OneToMany(() => Troop, (troop) => troop.buildDetails)
  troops: Troop[];

  @Column()
  health: number;

  @Column()
  buildTimeMS: number;

  @Column()
  attackPower: number;
}
