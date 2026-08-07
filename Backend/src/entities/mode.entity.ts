import {
  Column,
  Entity,
  JoinTable,
  ManyToMany,
  OneToMany,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Game } from './game.entity';
import { TroopBuildDetails } from './troopBuildDetails.entity';

@Entity('modes')
export class Mode {
  @PrimaryGeneratedColumn()
  id: number;

  @Column({ unique: true })
  name: string;

  @Column()
  description: string;

  @Column()
  maxPlayers: number;

  @Column({ default: true })
  isActive: boolean;

  @Column()
  thumbnailUrl: string;

  @Column()
  geoJsonUrl: string;

  @Column()
  infiniteDrag: boolean;

  @Column()
  minZoom: number;

  @Column()
  maxZoom: number;

  @Column()
  cameraBoundXMin: number;

  @Column()
  cameraBoundXMax: number;

  @Column()
  cameraBoundYMin: number;

  @Column()
  cameraBoundYMax: number;

  @Column('simple-array')
  countries: string[];

  @OneToMany(() => Game, (game) => game.mode)
  games: Game[];

  @ManyToMany(
    () => TroopBuildDetails,
    (troopBuildDetails) => troopBuildDetails.availableModes,
  )
  @JoinTable({
    name: 'troop_build_details_modes', // optional explicit junction table name
    joinColumn: { name: 'troopBuildDetailsId' },
    inverseJoinColumn: { name: 'modeId' },
  })
  availableTroops: TroopBuildDetails[];

  constructor(
    name: string,
    description: string,
    maxPlayers: number,
    thumbnailUrl: string,
    geoJsonUrl: string,
    infiniteDrag: boolean,
    minZoom: number,
    maxZoom: number,
    isActive: boolean,
    cameraBoundXMin: number,
    cameraBoundXMax: number,
    cameraBoundYMin: number,
    cameraBoundYMax: number,
    countries: string[],
  ) {
    this.name = name;
    this.description = description;
    this.maxPlayers = maxPlayers;
    this.thumbnailUrl = thumbnailUrl;
    this.geoJsonUrl = geoJsonUrl;
    this.infiniteDrag = infiniteDrag;
    this.minZoom = minZoom;
    this.maxZoom = maxZoom;
    this.isActive = isActive;
    this.cameraBoundXMin = cameraBoundXMin;
    this.cameraBoundXMax = cameraBoundXMax;
    this.cameraBoundYMin = cameraBoundYMin;
    this.cameraBoundYMax = cameraBoundYMax;
    this.countries = countries;
  }
}
