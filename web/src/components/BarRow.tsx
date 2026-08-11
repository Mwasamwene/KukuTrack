import './BarRow.css';

interface BarRowProps {
  data: { name: string; amount: number }[];
  color: string;
  legend: string;
  valueFormatter: (value: number) => string;
}

export default function BarRows({ data, color, legend, valueFormatter }: BarRowProps) {
  const max = Math.max(...data.map((d) => d.amount), 1);

  return (
    <div>
      <div className="bar-legend">
        <span className="bar-legend-dot" style={{ background: color }} />
        {legend}
      </div>
      <div className="bar-rows">
        {data.map((d) => (
          <div className="bar-row" key={d.name}>
            <div className="bar-row-label">{d.name}</div>
            <div className="bar-row-track">
              <div className="bar-row-fill" style={{ width: `${Math.max(4, (d.amount / max) * 100)}%`, background: color }} />
            </div>
            <div className="bar-row-value">{valueFormatter(d.amount)}</div>
          </div>
        ))}
      </div>
    </div>
  );
}
