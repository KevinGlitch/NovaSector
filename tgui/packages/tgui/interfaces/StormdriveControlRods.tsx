// STORMDRIVE MODULE UI FILE - ported from NSV13
import { Button, NoticeBox, ProgressBar, Section } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type ControlRod = {
  name: string;
  id: string;
  health: number;
  max_health: number;
};

type Data = {
  mounted_control_rods: ControlRod[];
  maintenance: BooleanLike;
  running: BooleanLike;
};

export const StormdriveControlRods = (props) => {
  const { act, data } = useBackend<Data>();
  const { mounted_control_rods = [] } = data;

  return (
    <Window theme="hackerman" width={460} height={500}>
      <Window.Content scrollable>
        {!!data.running && (
          <NoticeBox danger>
            The reactor is running! Removing a control rod now is likely to be
            fatal.
          </NoticeBox>
        )}
        {!data.maintenance && !data.running && (
          <NoticeBox>
            Engage maintenance mode from the reactor control console to safely
            add or remove control rods.
          </NoticeBox>
        )}
        <Section title="Installed Control Rods">
          {mounted_control_rods.length === 0 && 'No control rods installed.'}
          {mounted_control_rods.map((rod) => (
            <Section key={rod.id} title={rod.name}>
              <Button
                fluid
                icon="eject"
                onClick={() => act('remove_rod', { target: rod.id })}
              >
                {`Eject ${rod.name}`}
              </Button>
              <ProgressBar
                value={rod.max_health > 0 ? rod.health / rod.max_health : 0}
                ranges={{
                  good: [0.66, Infinity],
                  average: [0.33, 0.66],
                  bad: [-Infinity, 0.33],
                }}
              />
            </Section>
          ))}
        </Section>
      </Window.Content>
    </Window>
  );
};
