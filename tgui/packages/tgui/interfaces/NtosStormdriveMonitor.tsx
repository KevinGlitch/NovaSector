// STORMDRIVE MODULE UI FILE - ported from NSV13
import { Button, NoticeBox, Section } from 'tgui-core/components';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import {
  StormdriveStatistics,
  type StormdriveStats,
} from './StormdriveConsole';

export const NtosStormdriveMonitor = (props) => {
  const { act, data } = useBackend<StormdriveStats>();

  return (
    <NtosWindow width={440} height={400}>
      <NtosWindow.Content scrollable>
        <Section
          title="Storm Drive Status"
          buttons={
            <Button icon="search" onClick={() => act('swap_reactor')}>
              Change Reactor
            </Button>
          }
        >
          {data.linked ? (
            <StormdriveStatistics data={data} />
          ) : (
            <NoticeBox>No storm drive selected.</NoticeBox>
          )}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
