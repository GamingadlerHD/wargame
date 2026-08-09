import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Country } from 'src/entities/country.entity';
import { Territory } from 'src/entities/territory.entity';
import { Repository } from 'typeorm/repository/Repository.js';

@Injectable()
export class TerritoryService {
  constructor(
    @InjectRepository(Territory)
    private readonly territoryRepository: Repository<Territory>,
    @InjectRepository(Country)
    private readonly countryRepository: Repository<Country>,
  ) {}
  async getTerritoryByGameAndPoligon(
    userId: number,
    gameId: number,
    poligonId: string,
  ) {
    const territory = await this.territoryRepository.findOne({
      where: { gameId, jsonPoligonId: poligonId },
      relations: ['owner'],
    });

    const country = await this.countryRepository.findOne({
      where: {
        name: territory?.owner?.country || territory?.defaultOwnerCountry,
      },
    });

    const isOwner = territory?.owner?.userId === userId;

    return {
      id: territory?.id,
      ownerCountryCode: country?.code,
      ownerCountryName: country?.name,
      isOwner,
      productionDetails: [], // Placeholder for production details
      buildingDetails: [], // Placeholder for building details
    };
  }
}
