import React from "react";

interface MonthSwitcherProps {
  currentMonth: string; // YYYY-MM
  onMonthChange: (month: string) => void;
}

export const MonthSwitcher: React.FC<MonthSwitcherProps> = ({
  currentMonth,
  onMonthChange,
}) => {
  const [yearStr, monthStr] = currentMonth.split("-");
  const year = parseInt(yearStr, 10);
  const month = parseInt(monthStr, 10); // 1 to 12

  const dateObj = new Date(year, month - 1, 1);
  const displayLabel = dateObj.toLocaleDateString("en-IN", {
    month: "long",
    year: "numeric",
  });

  const handlePrev = () => {
    const prevDate = new Date(year, month - 2, 1);
    const y = prevDate.getFullYear();
    const m = (prevDate.getMonth() + 1).toString().padStart(2, "0");
    onMonthChange(`${y}-${m}`);
  };

  const handleNext = () => {
    const nextDate = new Date(year, month, 1);
    const y = nextDate.getFullYear();
    const m = (nextDate.getMonth() + 1).toString().padStart(2, "0");
    onMonthChange(`${y}-${m}`);
  };

  return (
    <div className="month-switcher">
      <div className="month-display-title">{displayLabel}</div>
      <div className="month-nav-controls">
        <button
          type="button"
          className="btn btn-sm"
          onClick={handlePrev}
          title="Previous month"
        >
          &larr; Prev
        </button>
        <input
          type="month"
          className="month-picker-input"
          value={currentMonth}
          onChange={(e) => {
            if (e.target.value) {
              onMonthChange(e.target.value);
            }
          }}
          aria-label="Select month"
        />
        <button
          type="button"
          className="btn btn-sm"
          onClick={handleNext}
          title="Next month"
        >
          Next &rarr;
        </button>
      </div>
    </div>
  );
};
