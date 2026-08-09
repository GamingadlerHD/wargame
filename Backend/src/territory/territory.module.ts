import { Module } from '@nestjs/common';
import { TerritoryService } from './territory.service';
import { TerritoryController } from './territory.controller';
import { TypeOrmModule } from '@nestjs/typeorm/dist/typeorm.module';
import { Territory } from 'src/entities/territory.entity';
import { Country } from 'src/entities/country.entity';

@Module({
  providers: [TerritoryService],
  controllers: [TerritoryController],
  imports: [TypeOrmModule.forFeature([Territory, Country])],
})
export class TerritoryModule {}
