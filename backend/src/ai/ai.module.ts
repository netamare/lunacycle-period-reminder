import { Module } from '@nestjs/common';
import { AiController } from './ai.controller';
import { AiService } from './ai.service';
import { ContextModule } from './context/context.module';
import { ConversationsModule } from './conversations/conversations.module';
import { SuggestionsModule } from './suggestions/suggestions.module';

@Module({
  controllers: [AiController],
  providers: [AiService],
  imports: [ContextModule, ConversationsModule, SuggestionsModule]
})
export class AiModule {}
