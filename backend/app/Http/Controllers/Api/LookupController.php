<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use App\Traits\ApiResponse;
use App\Models\Category;
use App\Models\UnitOfMeasure;
use App\Models\Location;
use App\Models\Building;
use App\Models\Level;
use App\Models\Department;
use App\Http\Requests\Lookup\StoreLookupRequest;
use App\Http\Requests\Lookup\UpdateLookupRequest;
use App\Http\Resources\CategoryResource;
use App\Http\Resources\UnitOfMeasureResource;
use App\Http\Resources\LocationResource;
use App\Http\Resources\BuildingResource;
use App\Http\Resources\LevelResource;
use App\Http\Resources\DepartmentResource;

class LookupController extends Controller
{
    use ApiResponse;

    // ── Categories ────────────────────────────────────────────────────────
    public function categoriesIndex() {
        return $this->success(CategoryResource::collection(Category::all()));
    }
    public function categoriesShow(Category $category) {
        return $this->success(new CategoryResource($category));
    }
    public function categoriesStore(StoreLookupRequest $request) {
        $category = Category::create($request->validated());
        return $this->success(new CategoryResource($category), 'Category created successfully', 201);
    }
    public function categoriesUpdate(UpdateLookupRequest $request, Category $category) {
        $category->update($request->validated());
        return $this->success(new CategoryResource($category), 'Category updated successfully');
    }
    public function categoriesDestroy(Category $category) {
        $category->delete();
        return $this->success(null, 'Category deleted successfully');
    }

    // ── Units of Measure ──────────────────────────────────────────────────
    public function unitsIndex() {
        return $this->success(UnitOfMeasureResource::collection(UnitOfMeasure::all()));
    }
    public function unitsShow(UnitOfMeasure $unit) {
        return $this->success(new UnitOfMeasureResource($unit));
    }
    public function unitsStore(StoreLookupRequest $request) {
        $unit = UnitOfMeasure::create($request->validated());
        return $this->success(new UnitOfMeasureResource($unit), 'Unit created successfully', 201);
    }
    public function unitsUpdate(UpdateLookupRequest $request, UnitOfMeasure $unit) {
        $unit->update($request->validated());
        return $this->success(new UnitOfMeasureResource($unit), 'Unit updated successfully');
    }
    public function unitsDestroy(UnitOfMeasure $unit) {
        $unit->delete();
        return $this->success(null, 'Unit deleted successfully');
    }

    // ── Locations ─────────────────────────────────────────────────────────
    public function locationsIndex() {
        return $this->success(LocationResource::collection(Location::with('level')->get()));
    }
    public function locationsShow(Location $location) {
        return $this->success(new LocationResource($location->load('level')));
    }
    public function locationsStore(StoreLookupRequest $request) {
        $location = Location::create($request->validated());
        return $this->success(new LocationResource($location->load('level')), 'Location created successfully', 201);
    }
    public function locationsUpdate(UpdateLookupRequest $request, Location $location) {
        $location->update($request->validated());
        return $this->success(new LocationResource($location->load('level')), 'Location updated successfully');
    }
    public function locationsDestroy(Location $location) {
        $location->delete();
        return $this->success(null, 'Location deleted successfully');
    }

    // ── Buildings ─────────────────────────────────────────────────────────
    public function buildingsIndex() {
        return $this->success(BuildingResource::collection(Building::with('department')->get()));
    }
    public function buildingsShow(Building $building) {
        return $this->success(new BuildingResource($building->load('department')));
    }
    public function buildingsStore(StoreLookupRequest $request) {
        $building = Building::create($request->validated());
        return $this->success(new BuildingResource($building->load('department')), 'Building created successfully', 201);
    }
    public function buildingsUpdate(UpdateLookupRequest $request, Building $building) {
        $building->update($request->validated());
        return $this->success(new BuildingResource($building->load('department')), 'Building updated successfully');
    }
    public function buildingsDestroy(Building $building) {
        $building->delete();
        return $this->success(null, 'Building deleted successfully');
    }

    // ── Levels ────────────────────────────────────────────────────────────
    public function levelsIndex() {
        return $this->success(LevelResource::collection(Level::with('building')->get()));
    }
    public function levelsShow(Level $level) {
        return $this->success(new LevelResource($level->load('building')));
    }
    public function levelsStore(StoreLookupRequest $request) {
        $level = Level::create($request->validated());
        return $this->success(new LevelResource($level->load('building')), 'Level created successfully', 201);
    }
    public function levelsUpdate(UpdateLookupRequest $request, Level $level) {
        $level->update($request->validated());
        return $this->success(new LevelResource($level->load('building')), 'Level updated successfully');
    }
    public function levelsDestroy(Level $level) {
        $level->delete();
        return $this->success(null, 'Level deleted successfully');
    }

    // ── Departments ───────────────────────────────────────────────────────
    public function departmentsIndex() {
        return $this->success(DepartmentResource::collection(Department::all()));
    }
    public function departmentsShow(Department $department) {
        return $this->success(new DepartmentResource($department));
    }
    public function departmentsStore(StoreLookupRequest $request) {
        $department = Department::create($request->validated());
        return $this->success(new DepartmentResource($department), 'Department created successfully', 201);
    }
    public function departmentsUpdate(UpdateLookupRequest $request, Department $department) {
        $department->update($request->validated());
        return $this->success(new DepartmentResource($department), 'Department updated successfully');
    }
    public function departmentsDestroy(Department $department) {
        $department->delete();
        return $this->success(null, 'Department deleted successfully');
    }
}
