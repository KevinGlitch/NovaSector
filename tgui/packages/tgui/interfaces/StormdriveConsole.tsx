// STORMDRIVE MODULE UI FILE - ported from NSV13
import {
  Box,
  Button,
  Chart,
  Flex,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
  Slider,
} from 'tgui-core/components';
import { formatPower } from 'tgui-core/format';
import { toFixed } from 'tgui-core/math';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

export type StormdriveStats = {
  linked: BooleanLike;
  heat: number;
  rod_integrity: number;
  control_rod_percent: number;
  last_power_produced: number;
  theoretical_maximum_power: number;
  reaction_rate: number;
  reactor_hot: number;
  reactor_critical: number;
  reactor_meltdown: number;
  reactor_stability: number;
  running: BooleanLike;
  waste_backpressure: BooleanLike;
  mole_threshold_very_high: number;
  mole_threshold_high: number;
  total_moles: number;
};

type ConsoleData = StormdriveStats & {
  pipe_open: BooleanLike;
  reactor_maintenance: BooleanLike;
  fuel_mix: number;
  composition: Record<string, number>;
  gas_records: Record<string, number[]>;
};

type GasDisplay = {
  key: string;
  label: string;
  color: string;
  stroke: string;
};

// Gas keys match GLOB.stormdrive_tracked_gases on the DM side.
const GASES: GasDisplay[] = [
  {
    key: 'constricted_plasma',
    label: 'Constricted Plasma',
    color: 'violet',
    stroke: 'rgba(100, 53, 201, 1)',
  },
  {
    key: 'plasma',
    label: 'Plasma',
    color: 'purple',
    stroke: 'rgba(163, 51, 200, 1)',
  },
  {
    key: 'tritium',
    label: 'Tritium',
    color: 'pink',
    stroke: 'rgba(224, 57, 151, 1)',
  },
  {
    key: 'o2',
    label: 'Oxygen',
    color: 'blue',
    stroke: 'rgba(33, 133, 208, 1)',
  },
  { key: 'n2', label: 'Nitrogen', color: 'red', stroke: 'rgba(255, 0, 0, 1)' },
  {
    key: 'co2',
    label: 'Carbon Dioxide',
    color: 'grey',
    stroke: 'rgba(118, 118, 118, 1)',
  },
  {
    key: 'water_vapor',
    label: 'Water Vapor',
    color: 'white',
    stroke: 'rgba(255, 255, 255, 1)',
  },
  {
    key: 'nob',
    label: 'Hyper-Noblium',
    color: 'teal',
    stroke: 'rgba(0, 181, 173, 1)',
  },
  {
    key: 'n2o',
    label: 'Nitrous Oxide',
    color: 'label',
    stroke: 'rgba(126, 144, 167, 1)',
  },
  {
    key: 'nitrium',
    label: 'Nitrium',
    color: 'brown',
    stroke: 'rgba(165, 103, 63, 1)',
  },
  { key: 'bz', label: 'BZ', color: 'orange', stroke: 'rgba(242, 113, 28, 1)' },
  {
    key: 'pluoxium',
    label: 'Pluoxium',
    color: 'olive',
    stroke: 'rgba(181, 204, 24, 1)',
  },
];

const percentOf = (part: number, whole: number) =>
  whole > 0 ? (part / whole) * 100 : 0;

/** Reactor statistics, shared between the control console and the NTOS monitor. */
export const StormdriveStatistics = (props: { data: StormdriveStats }) => {
  const { data } = props;
  const meltdown = data.reactor_meltdown || 1;
  const veryHigh = data.mole_threshold_very_high || 1;
  return (
    <LabeledList>
      <LabeledList.Item label="Temperature">
        <ProgressBar
          value={data.heat / meltdown}
          ranges={{
            good: [-Infinity, data.reactor_hot / meltdown],
            average: [
              data.reactor_hot / meltdown,
              data.reactor_critical / meltdown,
            ],
            bad: [data.reactor_critical / meltdown, Infinity],
          }}
        >
          {`${toFixed(data.heat)} °C`}
        </ProgressBar>
      </LabeledList.Item>
      <LabeledList.Item label="Stability">
        <ProgressBar
          value={data.reactor_stability / 100}
          ranges={{
            good: [0.75, Infinity],
            average: [0.3, 0.75],
            bad: [-Infinity, 0.3],
          }}
        >
          {`${toFixed(data.reactor_stability)} %`}
        </ProgressBar>
      </LabeledList.Item>
      <LabeledList.Item label="Rod Integrity">
        <ProgressBar
          value={data.rod_integrity / 100}
          ranges={{
            good: [0.5, Infinity],
            average: [0.15, 0.5],
            bad: [-Infinity, 0.15],
          }}
        >
          {`${toFixed(data.rod_integrity)} %`}
        </ProgressBar>
      </LabeledList.Item>
      <LabeledList.Item label="Rod Insertion">
        <ProgressBar value={data.control_rod_percent / 100}>
          {`${toFixed(data.control_rod_percent, 1)} %`}
        </ProgressBar>
      </LabeledList.Item>
      <LabeledList.Item label="Power Output">
        <ProgressBar
          value={data.last_power_produced / data.theoretical_maximum_power}
          ranges={{
            good: [0.2, Infinity],
            average: [0.08, 0.2],
            bad: [-Infinity, 0.08],
          }}
        >
          {formatPower(data.last_power_produced)}
        </ProgressBar>
      </LabeledList.Item>
      <LabeledList.Item label="Reaction Rate">
        <ProgressBar
          value={data.reaction_rate * 0.05}
          ranges={{
            good: [0.2, Infinity],
            average: [0.1, 0.2],
            bad: [-Infinity, 0.1],
          }}
        >
          {`${toFixed(data.reaction_rate, 2)} mol/s`}
        </ProgressBar>
      </LabeledList.Item>
      <LabeledList.Item label="Fuel Line Moles">
        <ProgressBar
          value={data.total_moles / veryHigh}
          ranges={{
            good: [
              data.reaction_rate / veryHigh,
              data.mole_threshold_high / veryHigh,
            ],
            average: [data.mole_threshold_high / veryHigh, Infinity],
            bad: [-Infinity, data.reaction_rate / veryHigh],
          }}
        >
          {`${toFixed(data.total_moles, 1)} mol`}
        </ProgressBar>
      </LabeledList.Item>
    </LabeledList>
  );
};

export const StormdriveConsole = (props) => {
  const { act, data } = useBackend<ConsoleData>();
  const { gas_records = {}, composition = {} } = data;
  const fuelRatio = data.total_moles > 0 ? data.fuel_mix / data.total_moles : 0;

  return (
    <Window theme="ntos" width={600} height={760}>
      <Window.Content scrollable>
        {!!data.waste_backpressure && (
          <NoticeBox danger>
            Waste line over-pressurized! Exhaust is backing up into the fuel
            line.
          </NoticeBox>
        )}
        <Section title="Control presets">
          <Button
            fluid
            icon="exclamation-triangle"
            color="bad"
            onClick={() => act('rods_1')}
          >
            AZ-1 - FULLY RAISE CONTROL RODS
          </Button>
          <Button
            fluid
            icon="temperature-high"
            color="average"
            onClick={() => act('rods_2')}
          >
            AZ-2 - HIGH TEMPERATURE OPERATION
          </Button>
          <Button
            fluid
            icon="temperature-low"
            color="yellow"
            onClick={() => act('rods_3')}
          >
            AZ-3 - NOMINAL OPERATION
          </Button>
          <Button
            fluid
            icon="snowflake"
            color="blue"
            onClick={() => act('rods_4')}
          >
            AZ-4 - COLD START
          </Button>
          <Button
            fluid
            icon="radiation-alt"
            color="bad"
            onClick={() => act('rods_5')}
          >
            AZ-5 - SCRAM
          </Button>
          <Button
            fluid
            icon="cog"
            selected={!!data.reactor_maintenance}
            onClick={() => act('maintenance')}
          >
            AZ-6 - MAINTENANCE MODE
          </Button>
          <Button
            fluid
            icon="gas-pump"
            selected={!!data.pipe_open}
            onClick={() => act('pipe')}
          >
            AZ-7 - FUEL DUMP
          </Button>
        </Section>
        <Section title="Control Rod Insertion">
          <Slider
            value={data.control_rod_percent}
            minValue={0}
            maxValue={100}
            step={1}
            stepPixelSize={5}
            unit="%"
            onChange={(e, value) =>
              act('control_rod_percent', {
                adjust: value,
              })
            }
          />
        </Section>
        <Section title="Statistics">
          <StormdriveStatistics data={data} />
          <Box mt={1}>
            <LabeledList>
              <LabeledList.Item label="Fuel Ratio">
                <ProgressBar
                  value={fuelRatio}
                  ranges={{
                    good: [0.25, Infinity],
                    average: [0.125, 0.25],
                    bad: [-Infinity, 0.125],
                  }}
                >
                  {`${toFixed(fuelRatio * 100)} %`}
                </ProgressBar>
              </LabeledList.Item>
            </LabeledList>
          </Box>
        </Section>
        <Section title="Fuel Line Composition">
          <Flex>
            <Flex.Item width="230px">
              <LabeledList>
                {GASES.map((gas) => {
                  const percent = percentOf(
                    composition[gas.key] || 0,
                    data.total_moles,
                  );
                  return (
                    <LabeledList.Item key={gas.key} label={gas.label}>
                      <ProgressBar
                        value={percent}
                        minValue={0}
                        maxValue={100}
                        color={gas.color}
                      >
                        {`${toFixed(percent)} %`}
                      </ProgressBar>
                    </LabeledList.Item>
                  );
                })}
              </LabeledList>
            </Flex.Item>
            <Flex.Item grow={1} ml={1}>
              <Section fill position="relative" height="100%" minHeight="260px">
                {GASES.map((gas) => {
                  const record = gas_records[gas.key] || [];
                  const chartData = record.map(
                    (value, i) => [i, value] as [number, number],
                  );
                  return (
                    <Chart.Line
                      key={gas.key}
                      fillPositionedParent
                      data={chartData}
                      rangeX={[0, Math.max(chartData.length - 1, 1)]}
                      rangeY={[0, 100]}
                      strokeColor={gas.stroke}
                      fillColor="rgba(0, 0, 0, 0)"
                    />
                  );
                })}
              </Section>
            </Flex.Item>
          </Flex>
        </Section>
      </Window.Content>
    </Window>
  );
};
